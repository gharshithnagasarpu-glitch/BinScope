import AppKit
import ScreenCaptureKit
import Speech
import AVFoundation
import SwiftUI

enum ScanOutcome {
    case unchanged(ScopedFrameKey)
    case captured(lines: [Line], rows: [OCRRow], identity: NativeSAPWindowIdentity, title: String, pid: pid_t, fingerprint: ScopedFrameKey?, channels: [CommunicationChannelRow])
}

enum Input {
    static func windowInventory() async throws -> (eligible:[SCWindow],diagnostic:String) {
        let snapshot=try await SCShareableContent.excludingDesktopWindows(true,onScreenWindowsOnly:true)
        // Expose aggregate reasons only for the known native SAP application owners.
        // No titles, IDs, or metadata for unrelated windows.
        let sap=snapshot.windows.filter {
            $0.owningApplication?.bundleIdentifier == NativeSAPWindowIdentity.expectedBundle &&
            NativeSAPWindowIdentity.allowedOwner($0.owningApplication?.applicationName)
        }
        let eligible=sap.filter {
            NativeSAPWindowIdentity.allowed(bundle:$0.owningApplication?.bundleIdentifier,owner:$0.owningApplication?.applicationName,title:$0.title,layer:$0.windowLayer,width:Double($0.frame.width),height:Double($0.frame.height))
        }
        let invalidTitle=sap.filter {NativeSAPWindowIdentity.parse($0.title ?? "") == nil}.count
        let invalidSizeLayer=sap.filter {$0.windowLayer != 0 || $0.frame.width <= 500 || $0.frame.height <= 350}.count
        var diagnostic="Native SAP windows: \(sap.count), eligible signed-in sessions: \(eligible.count)."
        if eligible.isEmpty {
            diagnostic += " Title unavailable or launcher: \(invalidTitle); undersized or non-main: \(invalidSizeLayer). Bring the full signed-in SAP session forward and refresh."
        } else if eligible.count>1 {
            diagnostic += " Multiple sessions: explicitly choose the intended SID/session/client; no automatic selection."
        }
        return (eligible,diagnostic)
    }
    static func windows() async throws -> [SCWindow] {try await windowInventory().eligible}
    static func scan(_ id: CGWindowID) async throws -> [Line] {
        let outcome = try await scanIfChanged(id, pinnedTitle: nil, pinnedPID: nil, previousFingerprint: nil)
        switch outcome {
        case .captured(let lines, _, _, _, _, _, _): return lines
        case .unchanged: throw LocalFailure("No readable capture produced.")
        }
    }
    static func scanIfChanged(
        _ id: CGWindowID,
        pinnedTitle: String?,
        pinnedPID: pid_t?,
        previousFingerprint: ScopedFrameKey?
    ) async throws -> ScanOutcome {
        guard let w = try await windows().first(where: { $0.windowID == id }),
              let title = w.title,
              let identity = NativeSAPWindowIdentity.parse(title),
              let originalOwner = w.owningApplication?.processID else {
            throw LocalFailure("The selected native SAP session is no longer visible.")
        }
        if let pinnedTitle, pinnedTitle != title {
            throw LocalFailure("The selected native SAP session title changed. Observation paused.")
        }
        if let pinnedPID, pinnedPID != originalOwner {
            throw LocalFailure("The selected native SAP session owner changed. Observation paused.")
        }
        let filter = SCContentFilter(desktopIndependentWindow: w)
        let cfg = SCStreamConfiguration()
        cfg.showsCursor = false
        let scale = min(2, 3000 / max(1, w.frame.width))
        cfg.width = Int(w.frame.width * scale)
        cfg.height = Int(w.frame.height * scale)
        let captureStart=ProcessInfo.processInfo.systemUptime
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: cfg)
        PerformanceMetrics.shared.elapsed(.capture,since:captureStart)
        let fingerprint=await Task.detached(priority:.userInitiated) {
            let started=ProcessInfo.processInfo.systemUptime
            defer{PerformanceMetrics.shared.elapsed(.frameDigest,since:started)}
            return FrameFingerprint.compute(image).map{ScopedFrameKey(windowID:id,title:title,pid:originalOwner,fingerprint:$0)}
        }.value
        try Task.checkCancellation()
        if let prev = previousFingerprint, let fp = fingerprint, prev == fp {
            guard let after = try await windows().first(where: { $0.windowID == id }),
                  after.title == title,
                  after.owningApplication?.processID == originalOwner else {
                throw LocalFailure("The native SAP session changed during observation. Observation paused.")
            }
            return .unchanged(fp)
        }
        let (lines,rows) = try await Task.detached(priority:.userInitiated) {
            let raw=try recognizeRaw(image)
            let rows=reconstructRows(raw)
            return (rows.flatMap(\.lines),rows)
        }.value
        try Task.checkCancellation()
        let raw = rows.map(\.text).joined(separator: "\n")
        guard SAPDisplay.identify(raw) != .blocked else {
            throw LocalFailure("Could not identify a readable SAP session. Open a full SAP window without sign-in prompts, or paste the relevant message.")
        }
        let finalLines = lines + [Line(text: identity.evidenceLine, box: .zero, confidence: 1)]
        let finalRows = reconstructRows(finalLines)
        let channels=await Task.detached(priority:.userInitiated) {parseCommunicationChannels(rows:finalRows,image:image)}.value
        try Task.checkCancellation()
        guard let after = try await windows().first(where: { $0.windowID == id }),
              after.title == title,
              after.owningApplication?.processID == originalOwner else {
            throw LocalFailure("The native SAP session changed during capture. No reading retained.")
        }
        return .captured(lines: finalLines, rows: finalRows, identity: identity, title: title, pid: originalOwner, fingerprint: fingerprint, channels:channels)
    }
}
@MainActor final class Audio:ObservableObject {
    @Published var listening=false
    @Published var issue=""
    private let engine=AVAudioEngine()
    private let speaker=AVSpeechSynthesizer()
    private var speech:SFSpeechRecognitionTask?
    private var request:SFSpeechAudioBufferRecognitionRequest?
    private var token=UUID()
    private var tapped=false
    func say(_ text:String) {
        stop()
        speaker.speak(AVSpeechUtterance(string:text))
    }
    func stop(){
        token=UUID();listening=false
        if tapped{engine.inputNode.removeTap(onBus:0);tapped=false}
        engine.stop();request?.endAudio();speech?.cancel();speech=nil;request=nil
        speaker.stopSpeaking(at:.immediate)
    }
    func start(_ receive:@escaping(String)->Void){
        stop();issue="";let key=token
        Task { [self] in
            let perm=await withCheckedContinuation{continuation in SFSpeechRecognizer.requestAuthorization{continuation.resume(returning:$0)}}
            guard perm == .authorized,await AVCaptureDevice.requestAccess(for:.audio),let rec=SFSpeechRecognizer(locale:Locale(identifier:"en-US")),rec.supportsOnDeviceRecognition,rec.isAvailable else {issue="On-device English dictation is unavailable. Type your question instead.";return}
            guard key==token else{return}
            let input=engine.inputNode
            let format=input.outputFormat(forBus:0)
            guard format.sampleRate>0,format.channelCount>0 else{issue="No microphone available.";return}
            let job=SFSpeechAudioBufferRecognitionRequest()
            job.requiresOnDeviceRecognition=true;job.shouldReportPartialResults=true
            request=job
            speech=rec.recognitionTask(with:job){[weak self] result,error in
                DispatchQueue.main.async {
                    guard let self,key==self.token else{return}
                    if let result{receive(result.bestTranscription.formattedString)}
                    if result?.isFinal==true || error != nil {self.stop();if let error {self.issue=error.localizedDescription}}
                }
            }
            input.installTap(onBus:0,bufferSize:1024,format:format){buf,_ in job.append(buf)}
            tapped=true
            do {try engine.start();listening=true} catch {stop();issue=error.localizedDescription}
            try? await Task.sleep(nanoseconds:30_000_000_000)
            if token==key{stop()}
        }
    }
}

@MainActor func activeWindow(_ id: CGWindowID, expectedTitle: String? = nil, expectedPID: pid_t? = nil) -> Bool {
    guard let app = NSWorkspace.shared.frontmostApplication,
          let rows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]],
          let first = rows.first(where: { ($0[kCGWindowLayer as String] as? Int) == 0 }),
          let winPID = first[kCGWindowOwnerPID as String] as? pid_t,
          winPID == app.processIdentifier,
          let winID = first[kCGWindowNumber as String] as? CGWindowID,
          let layer = first[kCGWindowLayer as String] as? Int else { return false }
    let ownerName = (first[kCGWindowOwnerName as String] as? String) ?? app.localizedName
    let appName = app.localizedName
    guard NativeSAPWindowIdentity.allowedOwner(appName),
          let bounds=first[kCGWindowBounds as String] as? [String:Any],
          let width=bounds["Width"] as? NSNumber,let height=bounds["Height"] as? NSNumber,
          width.doubleValue>500,height.doubleValue>350 else{return false}
    return NativeSAPWindowIdentity.matchesFrontmost(
        bundle: app.bundleIdentifier,
        owner: ownerName,
        title: first[kCGWindowName as String] as? String,
        pid: winPID,
        windowID: winID,
        expectedPID: expectedPID,
        expectedTitle: expectedTitle,
        expectedWindowID: id,
        layer: layer
    )
}

final class CameraFrame:NSObject,AVCaptureVideoDataOutputSampleBufferDelegate,@unchecked Sendable{
    private let queue=DispatchQueue(label:"local.binscope.camera")
    private let session=AVCaptureSession()
    private var pending:CheckedContinuation<CGImage,Error>?
    private var count=0
    func read() async throws ->CGImage{
        guard await AVCaptureDevice.requestAccess(for:.video) else{throw LocalFailure("Camera access was not granted.")}
        try Task.checkCancellation()
        return try await withTaskCancellationHandler(operation:{
            try await withCheckedThrowingContinuation{reply in
                self.queue.async {
                    self.pending=reply
                    do{
                        guard let camera=AVCaptureDevice.default(for:.video) else{throw LocalFailure("No camera available.")}
                        let input=try AVCaptureDeviceInput(device:camera)
                        let output=AVCaptureVideoDataOutput()
                        output.alwaysDiscardsLateVideoFrames=true
                        output.setSampleBufferDelegate(self,queue:self.queue)
                        guard self.session.canAddInput(input) else{throw LocalFailure("Camera unavailable.")}
                        self.session.addInput(input)
                        guard self.session.canAddOutput(output) else{throw LocalFailure("No camera output.")}
                        self.session.addOutput(output)
                        self.session.startRunning()
                        self.queue.asyncAfter(deadline:.now()+6){self.end(.failure(LocalFailure("No readable frame. Try again.")))}
                    }catch{self.end(.failure(error))}
                }
            }
        },onCancel:{self.queue.async{self.end(.failure(CancellationError()))}})
    }
    private func end(_ result:Result<CGImage,Error>){
        guard let p=pending else{return}
        pending=nil
        if session.isRunning{session.stopRunning()}
        p.resume(with:result)
    }
    func captureOutput(_ output:AVCaptureOutput,didOutput sampleBuffer:CMSampleBuffer,from connection:AVCaptureConnection){
        count+=1
        guard pending != nil,count>6,let buffer=CMSampleBufferGetImageBuffer(sampleBuffer) else{return}
        let image=CIImage(cvPixelBuffer:buffer)
        if let frame=CIContext().createCGImage(image,from:image.extent){end(.success(frame))}
    }
}

// The adapter holds object references to its own AppKit window and one allowlisted control.
// It does not use global input, accessibility permissions or remote desktop transport.
@MainActor final class LocalMonitorWindow: NSObject, NSWindowDelegate {
    static let shared = LocalMonitorWindow()
    private var window: NSWindow?
    private var disclosure: NSButton?
    private var children: NSTextField?
    private var message: NSTextField?
    private var fault: NSPopUpButton?
    private var preview: MonitorNavigationPreview?
    private var session = UUID()
    private var windowID = UUID()
    private let scope = MonitorScope(system:"TST",client:"100",warehouse:"1010")
    private var attempted = false
    private let controlID = NSUserInterfaceItemIdentifier("LocalFixture.Documents")
    private(set) var audit = AuditTrail()
    private var auditLabel: NSTextField?

    func open() {
        if let window {window.makeKeyAndOrderFront(nil);return}
        session = UUID()
        windowID = UUID()
        attempted = false
        let target = NSWindow(contentRect:NSRect(x:0,y:0,width:640,height:310),
            styleMask:[.titled,.closable],backing:.buffered,defer:false)
        target.title = "BinScope · Isolated monitor"
        target.isReleasedWhenClosed = false
        target.delegate = self
        window = target
        let heading = NSTextField(labelWithString:"Warehouse Management Monitor · TST/100/1010")
        heading.font = .boldSystemFont(ofSize:16)
        let toggle = NSButton(checkboxWithTitle:"Documents expanded",target:self,action:#selector(disclose))
        toggle.identifier = controlID
        disclosure = toggle
        let nodes = NSTextField(labelWithString:"Warehouse Order     Warehouse Task")
        nodes.isHidden = true
        children = nodes
        let picker = NSPopUpButton()
        picker.addItems(withTitles:["Normal","Duplicate control","Unsupported layout","Wrong warehouse","Expired preview","Unexpected modal","Missing readback"])
        picker.setAccessibilityLabel("Test condition")
        fault = picker
        let buttons = NSStackView(views:[
            NSButton(title:"Preview Expand Documents",target:self,action:#selector(prepare)),
            NSButton(title:"Run display step",target:self,action:#selector(run)),
            NSButton(title:"Stop",target:self,action:#selector(stop))
        ])
        let status = NSTextField(wrappingLabelWithString:"Choose Preview to begin.")
        message = status
        let auditText = NSTextField(wrappingLabelWithString:"Audit: awaiting preview.")
        auditText.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        auditText.textColor = .secondaryLabelColor
        auditLabel = auditText
        let stack = NSStackView(views:[heading,toggle,nodes,picker,buttons,status,auditText])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 15
        stack.translatesAutoresizingMaskIntoConstraints = false
        target.contentView?.addSubview(stack)
        if let content = target.contentView {
            NSLayoutConstraint.activate([
                stack.leadingAnchor.constraint(equalTo:content.leadingAnchor,constant:24),
                stack.trailingAnchor.constraint(equalTo:content.trailingAnchor,constant:-24),
                stack.topAnchor.constraint(equalTo:content.topAnchor,constant:22)
            ])
        }
        target.center()
        target.makeKeyAndOrderFront(nil)
    }
    private func descendants(_ root:NSView) -> [NSView] {
        [root] + root.subviews.flatMap { descendants($0) }
    }
    private func observe() -> MonitorNavigationSnapshot? {
        guard let window, let root = window.contentView, let disclosure, let children,
              window.isVisible, window.isKeyWindow, NSApp.isActive, window.attachedSheet == nil,
              NSApp.modalWindow == nil else {return nil}
        let controls = descendants(root).filter { $0.identifier == controlID }
        guard controls.count == 1, controls.first === disclosure, !disclosure.isHiddenOrHasHiddenAncestor,
              disclosure.window === window, disclosure.isEnabled, children.window === window,
              (disclosure.state == .on) == !children.isHidden,
              fault?.titleOfSelectedItem != "Duplicate control",
              fault?.titleOfSelectedItem != "Unsupported layout",
              fault?.titleOfSelectedItem != "Unexpected modal" else {return nil}
        let observedScope = fault?.titleOfSelectedItem == "Wrong warehouse"
            ? MonitorScope(system:"TST",client:"100",warehouse:"1011") : scope
        return MonitorNavigationSnapshot(session:session,window:windowID,scope:observedScope,
            documentsExpanded:disclosure.state == .on)
    }
    private func syncAudit() {
        let tail = audit.events.suffix(3).map { "#\($0.seq) [\($0.phase.rawValue):\($0.verdict)] \($0.message)" }
        auditLabel?.stringValue = tail.isEmpty ? "Audit: empty" : tail.joined(separator: "\n")
    }
    @objc private func prepare() {
        preview = nil
        guard !attempted, let snapshot = observe(), snapshot.scope == scope, !snapshot.documentsExpanded else {
            message?.stringValue = "Blocked. Check the local window, scope and collapsed Documents control."
            audit.record(phase: .preflight, verdict: "BLOCKED", scope: "TST/100/1010", controlID: controlID.rawValue, message: "Preview rejected by local fixture guard.")
            syncAudit()
            return
        }
        preview = MonitorNavigationPreview(action:.expandDocuments,expected:snapshot,issued:Date())
        message?.stringValue = "Preview ready for 30 seconds."
        audit.record(phase: .preview, verdict: "READY", scope: "TST/100/1010", controlID: controlID.rawValue, message: "Dry-run preview ready (30s TTL).")
        syncAudit()
    }
    @objc private func run() {
        defer {preview = nil; syncAudit()}
        guard let planned = preview, !attempted, let before = observe(),
              before == planned.expected, before.scope == scope, !before.documentsExpanded,
              (0..<30).contains(Date().timeIntervalSince(planned.issued)),
              fault?.titleOfSelectedItem != "Expired preview", let disclosure else {
            message?.stringValue = "Blocked. No control action dispatched."
            audit.record(phase: .preflight, verdict: "BLOCKED", scope: "TST/100/1010", controlID: controlID.rawValue, message: "Pre-dispatch verification failed; 0 actions sent.")
            return
        }
        attempted = true
        audit.record(phase: .dispatch, verdict: "SENT", scope: "TST/100/1010", controlID: controlID.rawValue, message: "Dispatched expandDocuments on local AppKit fixture.")
        switch planned.action {
        case .expandDocuments: disclosure.performClick(nil)
        }
        var expected = before
        expected.documentsExpanded = true
        if observe() == expected {
            message?.stringValue = "Verified. Documents expanded and both child nodes are visible."
            audit.record(phase: .readback, verdict: "VERIFIED", scope: "TST/100/1010", controlID: controlID.rawValue, message: "Independent readback confirmed child nodes visible.")
        } else {
            message?.stringValue = "Unverified. Readback failed. Close and reopen the local fixture to reset."
            audit.record(phase: .halt, verdict: "UNVERIFIED", scope: "TST/100/1010", controlID: controlID.rawValue, message: "Readback failed; halted with no retry.")
        }
    }
    @objc func stop() {
        preview = nil
        message?.stringValue = "Stopped. Preview cleared."
        audit.record(phase: .stop, verdict: "STOPPED", scope: "TST/100/1010", controlID: controlID.rawValue, message: "Preview cleared by Stop.")
        syncAudit()
    }
    @objc private func disclose() {
        if fault?.titleOfSelectedItem != "Missing readback" {
            children?.isHidden = disclosure?.state != .on
        }
    }
    func windowDidResignKey(_ notification: Notification) {stop()}
    func windowWillClose(_ notification: Notification) {
        stop()
        window = nil
    }
}
