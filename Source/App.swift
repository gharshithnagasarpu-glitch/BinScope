import SwiftUI
typealias LocalState<T> = SwiftUI.State<T>
import ScreenCaptureKit
import UniformTypeIdentifiers
import AppKit

@main struct BinScope: App {
    var body: some Scene {
        Window("BinScope  •  SAP EWM", id: "main") {
            Workspace()
                .frame(minWidth: 960, minHeight: 640)
                .onAppear {
                    Task.detached(priority: .utility) { warmVision() }
                    NSApp.activate(ignoringOtherApps: true)
                }
        }
        .defaultSize(width: 1240, height: 780)
    }
}

// MARK: - Design System

private extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

struct Palette {
    let scheme: ColorScheme
    private var dark: Bool { scheme == .dark }

    var canvas: Color { dark ? Color(hex: 0x171717) : Color(hex: 0xFFFFFF) }
    var sidebar: Color { dark ? Color(hex: 0x111111) : Color(hex: 0xF7F7F8) }
    var surface: Color { dark ? Color(hex: 0x212121) : Color(hex: 0xFFFFFF) }
    var surfaceElevated: Color { dark ? Color(hex: 0x2A2A2A) : Color(hex: 0xF3F4F6) }
    var surfaceHover: Color { dark ? Color.white.opacity(0.06) : Color.black.opacity(0.045) }
    var border: Color { dark ? Color.white.opacity(0.09) : Color.black.opacity(0.09) }
    var borderSubtle: Color { dark ? Color.white.opacity(0.05) : Color.black.opacity(0.05) }
    var textPrimary: Color { dark ? Color(hex: 0xECECEC) : Color(hex: 0x171717) }
    var textSecondary: Color { dark ? Color(hex: 0x9B9B9B) : Color(hex: 0x64646A) }
    var textTertiary: Color { dark ? Color(hex: 0x6E6E6E) : Color(hex: 0x9A9AA0) }
    var accent: Color { dark ? Color(hex: 0x10A37F) : Color(hex: 0x0D8A6A) }
    var accentSoft: Color { accent.opacity(dark ? 0.14 : 0.10) }
    var amber: Color { dark ? Color(hex: 0xF59E0B) : Color(hex: 0xD97706) }
    var amberSoft: Color { amber.opacity(dark ? 0.14 : 0.10) }
    var rose: Color { dark ? Color(hex: 0xEF4444) : Color(hex: 0xDC2626) }
    var roseSoft: Color { rose.opacity(dark ? 0.14 : 0.10) }
    var composerShadow: Color { dark ? Color.black.opacity(0.45) : Color.black.opacity(0.08) }
    var cardShadow: Color { dark ? Color.black.opacity(0.22) : Color.black.opacity(0.04) }
    var accentInk: Color { dark ? Color(hex: 0x06211A) : Color.white }
}

private struct HoverSurface: ViewModifier {
    let color: Color
    let radius: CGFloat
    let active: Bool
    @LocalState private var hovering = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(hovering && !active ? color : .clear)
            )
            .onHover { hovering = $0 }
    }
}

private extension View {
    func hoverSurface(_ color: Color, radius: CGFloat = 8, active: Bool = false) -> some View {
        modifier(HoverSurface(color: color, radius: radius, active: active))
    }

    func eyebrowStyle(_ color: Color) -> some View {
        self.font(.system(size: 10, weight: .semibold))
            .tracking(1.0)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}

// MARK: - Main Workspace

struct Workspace: View {
    @Environment(\.colorScheme) private var systemScheme
    @AppStorage("topic") var topic = 0
    @AppStorage("appearance") var appearance = 0

    @LocalState var readPath = ReadPath()
    @LocalState var timeline = EvidenceTimeline()
    @LocalState var auditTrail = AuditTrail()
    @LocalState var lastRows: [OCRRow] = []
    @LocalState var lastRowEvidence = ""
    @LocalState var lastChannels: [CommunicationChannelRow] = []
    private var currentRows: [OCRRow]? { evidence==lastRowEvidence && !lastRows.isEmpty ? lastRows : nil }
    private var currentChannels: [CommunicationChannelRow]? { evidence==lastRowEvidence && !lastChannels.isEmpty ? lastChannels : nil }
    @LocalState var autoFault: MockSAPFault = .none
    @LocalState var autoProvider = IsolatedMockSAPProvider()
    @LocalState var autoRunner: AutonomousStepRunner? = nil
    @LocalState var autoStatus = ""
    @LocalState var autoApprovedStepID: UUID? = nil
    @LocalState var autoForbiddenInput = ""
    @LocalState var target = ""
    @LocalState var includeNotes = false
    @LocalState var modelReady: Bool?
    @LocalState var chosenModel:LocalModelChoice = .auto
    @LocalState var answeredModel:LocalModelChoice = .fast
    @LocalState var importedVision:LocalVisionAttachment? = nil
    @LocalState var includeImportedImage=false
    @LocalState var trialApproved = false
    @LocalState var trialFocus = true
    @LocalState var trialMismatch = false
    @LocalState var trialLog = ""
    @LocalState var trialPreview: ActionPreview?
    @LocalState var monitorNavigation=MockMonitorNavigation()
    @LocalState var navigationFault="None"
    @LocalState var nativeSystem = ""
    @LocalState var nativeClient = ""
    @LocalState var nativeWarehouse = ""
    @LocalState var nativeInput = ""
    @LocalState var nativeReview: NativeDiscoveryReview? = nil
    @LocalState var nativeHeadingWorkflow = "pick"
    @LocalState var mockSession=MockOperatorSession()
    @LocalState var syntheticWorkflow=SyntheticWorkflow()
    @LocalState var workflowFault="None"
    @LocalState var mockAcknowledgement=true
    @LocalState var trainingQuestion = ""
    @LocalState var trainingPlan = ""
    @LocalState var evidence = ""
    @LocalState var capturedText: String?
    @LocalState var capturedAt: Date?
    @LocalState var intendedSystem = ""
    @LocalState var intendedClient = ""
    @LocalState var intendedWarehouse = ""
    @LocalState var question = ""
    @LocalState var submittedQuestion = ""
    @LocalState var guideAnswer = false
    @LocalState var screenAnswer = false
    @LocalState var answer = ""
    @LocalState var origin = "Manual entry"
    @LocalState var notice = ""
    @LocalState var checked = Set<Int>()
    @LocalState var running: Task<Void, Never>?
    @LocalState var key = UUID()
    @LocalState var windows: [SCWindow] = []
    @LocalState var choose = false
    @LocalState var watchMode = false
    @LocalState var trace = Trace()
    @LocalState var watching = false
    @LocalState var cameraConfirm = false
    @LocalState var floating = false
    @LocalState var page = 0
    @LocalState var env = Landscape.unknown
    @LocalState var note = ""
    @LocalState var kind = "Verified solution"
    @LocalState var lessons: [Lesson] = []
    @LocalState var showFile = false
    @LocalState var showDelete: Lesson?

    @LocalState var sidebarOpen = true
    @LocalState var inspectorOpen = true
    @LocalState var showManualEvidence = false
    @LocalState var evidenceExpanded = true
    @LocalState var copiedAnswer = false
    @LocalState var copiedNoteID: UUID?
    @LocalState var isSpeaking = false

    @StateObject var audio = Audio()

    var flow: Flow { flows[topic] }
    var local: [Lesson] { lessons.filter { $0.flow == flow.id } }
    let storage = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        .first!
        .appendingPathComponent("BinScope/lessons.json")

    private var p: Palette { Palette(scheme: systemScheme) }

    private var isHomeState: Bool {
        evidence.isEmpty && answer.isEmpty && submittedQuestion.isEmpty && !showManualEvidence && running == nil
    }

    private var evidenceLineCount: Int {
        evidence.split(whereSeparator: \.isNewline).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count
    }

    private var hasVerifiedNotes: Bool {
        local.contains(where: { $0.kind == "Verified solution" })
    }

    var body: some View {
        HStack(spacing: 0) {
            if sidebarOpen {
                sidebarRail
                    .frame(width: 236)
                    .background(p.sidebar)
                    .transition(.move(edge: .leading).combined(with: .opacity))
                Rectangle().fill(p.border).frame(width: 1)
            }

            VStack(spacing: 0) {
                headerBar
                Rectangle().fill(p.borderSubtle).frame(height: 1)

                Group {
                    if page == 0 {
                        investigateCanvas
                    } else if page == 1 {
                        memoryCanvas
                    } else {
                        permissionsCanvas
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(p.canvas)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if page == 0 && inspectorOpen {
                Rectangle().fill(p.border).frame(width: 1)
                checksInspector
                    .frame(width: 296)
                    .background(p.sidebar)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .background(p.canvas)
        .foregroundStyle(p.textPrimary)
        .tint(p.accent)
        .preferredColorScheme(appearance == 1 ? .dark : appearance == 2 ? .light : nil)
        .animation(.easeInOut(duration: 0.2), value: sidebarOpen)
        .animation(.easeInOut(duration: 0.2), value: inspectorOpen)
        .onAppear {
            if FileManager.default.fileExists(atPath: storage.path) {
                do {
                    lessons = try JSONDecoder().decode([Lesson].self, from: Data(contentsOf: storage))
                } catch {
                    notice = "Could not load case notes. Check the local file before saving."
                }
            }
        }
        .task(id:chosenModel) {
            modelReady=nil
            let selected=chosenModel
            while !Task.isCancelled {
                let ready=await localReady(selected)
                if !Task.isCancelled && chosenModel==selected {modelReady=ready}
                try? await Task.sleep(nanoseconds: 30_000_000_000)
            }
        }
        .onDisappear { stop() }
        .onChange(of: page) { _, _ in stop(); notice = "" }
        .onChange(of:chosenModel) {_,model in if model == .fast {includeImportedImage=false} }
        .onChange(of: env) { _, _ in
            if var r=autoRunner {r.stop();autoRunner=r;autoApprovedStepID=nil;autoStatus="Scope/landscape changed; stopped."}
        }
        .onChange(of: target) { _, _ in
            answer = ""
            if running != nil { stop() }
        }
        .onChange(of: evidence) { _, _ in
            answer = ""
            checked = []
            if importedVision?.evidence != evidence {importedVision=nil;includeImportedImage=false}
            if running != nil && !watching { stop() }
        }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.sessionDidResignActiveNotification)) { _ in
            clear()
        }
        .onReceive(DistributedNotificationCenter.default().publisher(for: Notification.Name("com.apple.screenIsLocked"))) { _ in
            clear()
        }
        .alert("Read text with the camera?", isPresented: $cameraConfirm) {
            Button("Read now") { camera() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Hold the EWM label in front of the camera. The camera will turn on briefly to read text on this Mac. No photo is saved.")
        }
        .sheet(isPresented: $choose) {
            windowChooserSheet
        }
        .fileImporter(isPresented: $showFile, allowedContentTypes: [.image]) { result in
            do {
                let url = try result.get()
                loadFile(url)
            } catch {
                notice = error.localizedDescription
            }
        }
        .alert("Delete this saved note?", isPresented: Binding(get: { showDelete != nil }, set: { if !$0 { showDelete = nil } })) {
            Button("Delete", role: .destructive) {
                if let x = showDelete { save(lessons.filter { $0.id != x.id }) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Left Sidebar Rail

    private var sidebarRail: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 8) {
                HStack(spacing: 9) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(p.accentSoft)
                            .frame(width: 26, height: 26)
                        Image(systemName: "shippingbox.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(p.accent)
                    }
                    Text("BinScope")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(p.textPrimary)
                }

                Spacer(minLength: 4)

                Button {
                    clear()
                    page = 0
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(p.textSecondary)
                        .frame(width: 26, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 6)
                .keyboardShortcut("n", modifiers: .command)
                .help("New case (⌘N)")

                Button {
                    sidebarOpen.toggle()
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(p.textSecondary)
                        .frame(width: 26, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 6)
                .keyboardShortcut("\\", modifiers: .command)
                .help("Hide sidebar (⌘\\)")
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 10)

            // Primary workspace switcher
            VStack(spacing: 2) {
                navRow(title: "Investigate", icon: "bubble.left.and.text.bubble.right", badge: nil, tag: 0)
                navRow(title: "Case notes", icon: "bookmark", badge: local.isEmpty ? nil : "\(local.count)", tag: 1)
                navRow(title: "Permissions", icon: "checkmark.shield", badge: nil, tag: 2)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 12)

            Rectangle().fill(p.borderSubtle).frame(height: 1).padding(.horizontal, 12)

            // Workflows header
            Text("Workflows")
                .eyebrowStyle(p.textTertiary)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 6)

            // Workflow list
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 2) {
                    ForEach(flows.indices, id: \.self) { i in
                        workflowRow(index: i)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 12)
            }

            // Footer
            Rectangle().fill(p.borderSubtle).frame(height: 1)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    Circle()
                        .fill(modelReady == true ? p.accent : modelReady == false ? p.amber : p.textTertiary)
                        .frame(width: 6, height: 6)
                    Text(modelReady == nil ? "Checking model…" : modelReady == true ? chosenModel.shortTitle+" · Local" : chosenModel.shortTitle+" unavailable")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(p.textSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    if modelReady == false {
                        Button {
                            Task { modelReady = await localReady(chosenModel) }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(p.textSecondary)
                                .frame(width: 20, height: 20)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .hoverSurface(p.surfaceHover, radius: 5)
                        .help("Check local model again")
                    }
                }

                Picker("Local AI", selection:$chosenModel) {
                    ForEach(LocalModelChoice.allCases){model in Text(model.rawValue).tag(model)}
                }.pickerStyle(.menu).disabled(running != nil)
                    .help("Auto uses deterministic guides first, then Fast or Deep according to the task. Manual choices remain available.")
                if chosenModel != .fast && importedVision != nil {
                    Toggle("Use imported image in Deep (local only)",isOn:$includeImportedImage)
                        .font(.caption2).disabled(running != nil)
                }

                HStack(spacing: 6) {
                    HStack(spacing: 2) {
                        appearanceButton(tag: 0, icon: "circle.lefthalf.filled", tip: "Match System")
                        appearanceButton(tag: 1, icon: "moon.fill", tip: "Dark")
                        appearanceButton(tag: 2, icon: "sun.max.fill", tip: "Light")
                    }
                    .padding(2)
                    .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(p.borderSubtle, lineWidth: 1))

                    Spacer(minLength: 4)

                    Text("Read-only · No cloud").help(PerformanceMetrics.shared.lastSummary().isEmpty ? "Local performance timings appear after a capture or analysis." : PerformanceMetrics.shared.lastSummary())
                        .font(.system(size: 10.5))
                        .foregroundStyle(p.textTertiary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private func navRow(title: String, icon: String, badge: String?, tag: Int) -> some View {
        let active = page == tag
        return Button {
            page = tag
        } label: {
            HStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 12.5, weight: active ? .semibold : .regular))
                    .foregroundStyle(active ? p.accent : p.textSecondary)
                    .frame(width: 18)
                Text(title)
                    .font(.system(size: 13, weight: active ? .medium : .regular))
                    .foregroundStyle(active ? p.textPrimary : p.textSecondary)
                Spacer(minLength: 4)
                if let badge {
                    Text(badge)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(active ? p.accent : p.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(active ? p.accentSoft : p.surfaceElevated, in: Capsule())
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(active ? p.surfaceElevated : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(active ? p.borderSubtle : .clear, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverSurface(p.surfaceHover, radius: 8, active: active)
    }

    private func workflowRow(index i: Int) -> some View {
        let item = flows[i]
        let active = topic == i
        return Button {
            if topic != i {
                clear()
                topic = i
            }
            page = 0
        } label: {
            HStack(spacing: 8) {
                Image(systemName: item.icon)
                    .font(.system(size: 12.5, weight: active ? .semibold : .regular))
                    .foregroundStyle(active ? p.accent : p.textTertiary)
                    .frame(width: 18)
                Text(item.name)
                    .font(.system(size: 12.5, weight: active ? .medium : .regular))
                    .foregroundStyle(active ? p.textPrimary : p.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if active {
                    Text(item.transaction.components(separatedBy: " · ").first ?? item.transaction)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(p.accent)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(p.accentSoft, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(active ? p.surfaceHover : .clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverSurface(p.surfaceHover, radius: 7, active: active)
    }

    private func appearanceButton(tag: Int, icon: String, tip: String) -> some View {
        let active = appearance == tag
        return Button {
            appearance = tag
        } label: {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(active ? p.textPrimary : p.textTertiary)
                .frame(width: 24, height: 20)
                .background(active ? p.surface : .clear, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(tip)
    }

    // MARK: - Minimal Header Bar

    private var headerBar: some View {
        HStack(spacing: 10) {
            if !sidebarOpen {
                Button {
                    sidebarOpen.toggle()
                } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(p.textSecondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 7)
                .keyboardShortcut("\\", modifiers: .command)
                .help("Show sidebar (⌘\\)")

                Button {
                    clear()
                    page = 0
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(p.textSecondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 7)
                .keyboardShortcut("n", modifiers: .command)
                .help("New case (⌘N)")
            }

            Menu {
                Section("Workflows") {
                    ForEach(flows.indices, id: \.self) { i in
                        Button {
                            if topic != i {
                                clear()
                                topic = i
                            }
                            page = 0
                        } label: {
                            HStack {
                                Text("\(flows[i].name)  (\(flows[i].transaction))")
                                if topic == i { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }
                Divider()
                Button("Case notes (\(local.count))") { page = 1 }
                Button("SAP permissions") { page = 2 }
            } label: {
                HStack(spacing: 7) {
                    Text(page == 2 ? "SAP permissions" : flow.name)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(p.textPrimary)
                    if page != 2 {
                        Text(flow.transaction)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(p.textSecondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    }
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(p.textTertiary)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .hoverSurface(p.surfaceHover, radius: 8)

            Spacer(minLength: 12)

            // Quiet Read-only badge
            HStack(spacing: 5) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("Read only")
                    .font(.system(size: 11.5, weight: .medium))
            }
            .foregroundStyle(p.accent)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(p.accentSoft, in: Capsule())

            // Pin window toggle
            Button {
                floating.toggle()
                NSApp.windows.first(where: { $0.title.contains("BinScope") })?.level = floating ? .floating : .normal
            } label: {
                Image(systemName: floating ? "pin.fill" : "pin")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(floating ? p.accent : p.textSecondary)
                    .frame(width: 28, height: 28)
                    .background(floating ? p.accentSoft : .clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .hoverSurface(p.surfaceHover, radius: 7, active: floating)
            .help("Keep above the SAP window")

            // Checks inspector drawer toggle
            if page == 0 {
                Button {
                    inspectorOpen.toggle()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "checklist")
                            .font(.system(size: 12, weight: .medium))
                        Text("Checks")
                            .font(.system(size: 12, weight: .medium))
                        Text("\(checked.count)/\(flow.checks.count)")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(inspectorOpen ? p.accent : p.textSecondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(inspectorOpen ? p.accentSoft : p.surfaceElevated, in: Capsule())
                    }
                    .foregroundStyle(inspectorOpen ? p.textPrimary : p.textSecondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(inspectorOpen ? p.surfaceHover : .clear, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 7, active: inspectorOpen)
                .help("Toggle display-only checks inspector")
            }

            // Stop button
            let activeRun = running != nil || watching
            Button {
                stop()
                notice = "Stopped. No SAP actions were sent."
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 9.5, weight: .semibold))
                    Text("Stop")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(activeRun ? p.rose : p.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(activeRun ? p.roseSoft : p.surfaceElevated, in: Capsule())
                .overlay(Capsule().stroke(activeRun ? p.rose.opacity(0.35) : p.borderSubtle, lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .keyboardShortcut(".", modifiers: .command)
            .help("Stop active operation (⌘.)")
        }
        .padding(.horizontal, 16)
        .frame(height: 50)
        .background(p.canvas)
    }

    // MARK: - Investigate Canvas

    private var investigateCanvas: some View {
        VStack(spacing: 0) {
            if !notice.isEmpty || !audio.issue.isEmpty {
                noticeBanner
                    .frame(maxWidth: 760)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
            }

            if isHomeState {
                ScrollView(.vertical, showsIndicators: false) {
                    homeHero
                        .frame(maxWidth: 760)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 48)
                        .frame(maxWidth: .infinity)
                }
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        if !evidence.isEmpty || showManualEvidence {
                            if readPath.current != nil {
                                Label(readPath.label,systemImage:"eye").foregroundStyle(p.accent).fixedSize(horizontal:false,vertical:true)
                            }
                            evidenceContextCard
                            if let hint=try? firstCheck(flow,evidence,target),let parsed=parseStructuredAnswer(hint) {
                                VStack(alignment:.leading,spacing:5){
                                    Label("First check · EWM guide",systemImage:"list.clipboard").foregroundStyle(p.accent).font(.headline)
                                    Text(parsed.nextCheck).foregroundStyle(p.textPrimary).textSelection(.enabled)
                                    Text(parsed.possibleCause).foregroundStyle(p.textSecondary)
                                }.frame(maxWidth:.infinity,alignment:.leading).padding(14).background(p.accentSoft,in:RoundedRectangle(cornerRadius:12))
                            }
                            if extractEvidenceIDs(evidence).filter({$0.count>=8}).count > 1 {
                                VStack(alignment:.leading, spacing:8) {
                                    Text("Choose one document").font(.headline)
                                    Text("Only lines with the selected ID will be analyzed. Check the warehouse and item before relying on the result.").foregroundStyle(p.textSecondary)
                                    ScrollView(.horizontal) {
                                        HStack {
                                            ForEach(extractEvidenceIDs(evidence).filter{$0.count>=8},id: \.self){ doc in
                                                Button {target=doc} label: {Label(doc,systemImage:target==doc ? "checkmark.circle.fill" : "circle").monospacedDigit()}
                                            }
                                        }
                                    }
                                }.foregroundStyle(p.textPrimary)
                            }
                        }

                        if !submittedQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            userQuestionBubble
                        }

                        if running != nil {
                            workingStateRow
                        }

                        if !answer.isEmpty && !(running != nil && answer == "Analyzing locally…") {
                            analysisResponseBlock
                        }

                        if !timeline.entries.isEmpty {
                            EvidenceTimelineSection(p: p, timeline: timeline)
                        }
                    }
                    .frame(maxWidth: 760, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 28)
                    .frame(maxWidth: .infinity)
                }
            }

            // Pinned floating bottom composer
            floatingComposer
                .frame(maxWidth: 760)
                .padding(.horizontal, 24)
                .padding(.top, 6)
                .padding(.bottom, 18)
                .frame(maxWidth: .infinity)
        }
    }

    private var noticeBanner: some View {
        let message = [notice, audio.issue].filter { !$0.isEmpty }.joined(separator: " ")
        return HStack(spacing: 9) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 13))
                .foregroundStyle(p.amber)
            Text(message)
                .font(.system(size: 12.5))
                .foregroundStyle(p.textPrimary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Button {
                notice = ""
                audio.issue = ""
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(p.textSecondary)
                    .frame(width: 22, height: 22)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .hoverSurface(p.surfaceHover, radius: 5)
            .help("Dismiss")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(p.amberSoft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(p.amber.opacity(0.28), lineWidth: 1)
        )
    }

    private var homeHero: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 18)

            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(p.accentSoft)
                        .frame(width: 44, height: 44)
                    Image(systemName: flow.icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(p.accent)
                }
                .padding(.bottom, 2)

                Text("What EWM issue are we investigating?")
                    .font(.system(size: 25, weight: .semibold))
                    .tracking(-0.3)
                    .foregroundStyle(p.textPrimary)
                    .multilineTextAlignment(.center)

                Text("\(flow.name) · \(flow.transaction) · Local on-device analysis")
                    .font(.system(size: 13.5))
                    .foregroundStyle(p.textSecondary)
                    .multilineTextAlignment(.center)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                starterCard(
                    icon: "macwindow",
                    title: "Read Native SAP",
                    subtitle: "Capture text directly from a visible native SAP session"
                ) {
                    listWindows()
                }
                starterCard(
                    icon: "photo",
                    title: "Open screenshot",
                    subtitle: "Run local Vision OCR on an image file"
                ) {
                    showFile = true
                }
                starterCard(
                    icon: "sparkles",
                    title: "Try training example",
                    subtitle: "Load sample \(flow.transaction) evidence for this guide"
                ) {
                    clear()
                    origin = "Training example"
                    evidence = flow.sample
                    evidenceExpanded = true
                }
                starterCard(
                    icon: "camera",
                    title: "Read label with camera",
                    subtitle: "Scan a printed warehouse label without saving"
                ) {
                    cameraConfirm = true
                }
            }
            .frame(maxWidth: 640)

            Spacer(minLength: 12)
        }
    }

    private func starterCard(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        StarterCardView(p: p, icon: icon, title: title, subtitle: subtitle, action: action)
    }

    // MARK: - Evidence Context Card

    private var evidenceContextCard: some View {
        let isSample = origin == "Training example"
        return VStack(alignment: .leading, spacing: 0) {
            // Card header
            HStack(spacing: 8) {
                Image(systemName: isSample ? "sparkles" : "doc.text.fill")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(isSample ? p.amber : p.accent)

                Text(origin)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isSample ? p.amber : p.textPrimary)

                if evidenceLineCount > 0 {
                    Text("\(evidenceLineCount) line\(evidenceLineCount == 1 ? "" : "s")")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(p.textTertiary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(p.surfaceElevated, in: Capsule())
                }

                Spacer(minLength: 6)

                if !evidence.isEmpty {
                    HStack(spacing: 6) {
                        TextField("Verify ID", text: $target)
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5, design: .monospaced))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .frame(width: 138)
                            .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(p.border, lineWidth: 1))

                        if !target.isEmpty {
                            let ok = targetMatchesEvidence(evidence, target)
                            HStack(spacing: 4) {
                                Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .font(.system(size: 10.5))
                                Text(ok ? "Exact match" : "Not verified").fixedSize()
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundStyle(ok ? p.accent : p.amber)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(ok ? p.accentSoft : p.amberSoft, in: Capsule())
                        }
                    }
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.16)) { evidenceExpanded.toggle() }
                } label: {
                    Image(systemName: evidenceExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.textSecondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 5)
                .help(evidenceExpanded ? "Collapse evidence" : "Expand evidence")

                Button {
                    clear()
                } label: {
                    Text("Clear")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(p.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 5)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)

            if let context = SAPScreenContext.read(evidence) {
                Rectangle().fill(p.borderSubtle).frame(height: 1)
                Label(context.observed, systemImage: "eye")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .help("Visible OCR context only; not authenticated identity or permission.")
            }

            if !evidence.isEmpty {
                let snap = SAPEvidenceSnapshot.extract(evidence, rows: currentRows,validatedSpatialChannels:currentChannels)
                if !snap.badgeItems.isEmpty || !snap.communicationChannels.isEmpty {
                    Rectangle().fill(p.borderSubtle).frame(height: 1)
                    EntityBadgesStrip(p: p, snapshot: snap)
                }
            }

            if SAPScreenContext.read(evidence) != nil || capturedText != nil {
                Rectangle().fill(p.borderSubtle).frame(height: 1)
                DisclosureGroup {
                    VStack(alignment:.leading,spacing:8) {
                        Text("Enter the intended scope independently. OCR comparison does not authenticate the session or authorize SAP changes.")
                            .font(.caption).foregroundStyle(p.textSecondary)
                        HStack {
                            TextField("SID",text:$intendedSystem).textFieldStyle(.roundedBorder).frame(width:72)
                            TextField("Client",text:$intendedClient).textFieldStyle(.roundedBorder).frame(width:72)
                            TextField("Warehouse",text:$intendedWarehouse).textFieldStyle(.roundedBorder).frame(width:112)
                        }
                        TimelineView(.periodic(from:.now,by:2)) { time in
                            let advice=guidedMonitorAdvice(evidence:evidence,
                                expected:.init(system:intendedSystem.trimmingCharacters(in:.whitespaces).uppercased(),
                                               client:intendedClient.trimmingCharacters(in:.whitespaces),
                                               warehouse:intendedWarehouse.trimmingCharacters(in:.whitespaces).uppercased()),
                                target:target,capturedText:capturedText,capturedAt:capturedAt,now:time.date)
                            Label(advice.message,systemImage:advice.matched ? "eye" : "exclamationmark.shield")
                                .font(.system(size:12)).foregroundStyle(advice.matched ? p.accent : p.amber)
                                .fixedSize(horizontal:false,vertical:true)
                        }
                    }.padding(.vertical,6)
                } label: { Label("Guided display-only navigation",systemImage:"point.topleft.down.curvedto.point.bottomright.up").font(.system(size:12,weight:.medium)) }
                .padding(.horizontal,12).padding(.vertical,8)
            }

            if evidenceExpanded {
                Rectangle().fill(p.borderSubtle).frame(height: 1)

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $evidence)
                        .font(.system(size: 12.5, design: .monospaced))
                        .lineSpacing(3)
                        .foregroundStyle(p.textPrimary)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .frame(minHeight: 88, maxHeight: 170)

                    if evidence.isEmpty {
                        Text("Paste the SAP status message, transaction, or log excerpt here.")
                            .font(.system(size: 12.5, design: .monospaced))
                            .foregroundStyle(p.textTertiary)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 10)
                            .allowsHitTesting(false)
                    }
                }
                .background(p.surfaceElevated.opacity(0.45))

                if let suggestedIndex = suggest(evidence), suggestedIndex != topic {
                    Rectangle().fill(p.borderSubtle).frame(height: 1)
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.triangle.branch")
                            .font(.system(size: 11))
                            .foregroundStyle(p.accent)
                        Text("This evidence looks like \(flows[suggestedIndex].name) (\(flows[suggestedIndex].transaction)).")
                            .font(.system(size: 12))
                            .foregroundStyle(p.textSecondary)
                        Spacer(minLength: 4)
                        Button("Switch guide") {
                            stop()
                            topic = suggestedIndex
                            checked = []
                            answer = ""
                            note = ""
                        }
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(p.accent)
                        .buttonStyle(.plain)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(p.accentSoft, in: Capsule())
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }

                if !trace.previous.isEmpty && !trace.change.isEmpty {
                    Rectangle().fill(p.borderSubtle).frame(height: 1)
                    DisclosureGroup("New lines since previous screen") {
                        Text(trace.change)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(p.textPrimary)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(p.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                }

                if !evidence.isEmpty {
                    Rectangle().fill(p.borderSubtle).frame(height: 1)
                    HStack(alignment: .top, spacing: 10) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(p.accent)
                            .frame(width: 3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Static guidance")
                                .eyebrowStyle(p.accent)
                            Text(guidance(evidence))
                                .font(.system(size: 12.5))
                                .lineSpacing(3)
                                .foregroundStyle(p.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .background(p.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(p.border, lineWidth: 1))
        .shadow(color: p.cardShadow, radius: 6, y: 2)
    }

    // MARK: - Conversation Stream

    private var userQuestionBubble: some View {
        HStack {
            Spacer(minLength: 80)
            Text(submittedQuestion.trimmingCharacters(in: .whitespacesAndNewlines))
                .font(.system(size: 14))
                .lineSpacing(3)
                .foregroundStyle(p.textPrimary)
                .textSelection(.enabled)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(p.borderSubtle, lineWidth: 1))
        }
    }

    private var workingStateRow: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(p.accentSoft)
                    .frame(width: 24, height: 24)
                ProgressView()
                    .controlSize(.small)
                    .scaleEffect(0.75)
            }
            Text(watching ? "Following SAP · Return to BinScope to pause" : "Analyzing locally with "+chosenModel.shortTitle+"…")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(p.textSecondary)
            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var analysisResponseBlock: some View {
        let report = verifyGrounding(answer, evidence: evidence, flow: flow)
        let structured = parseStructuredAnswer(answer)
        let flaggedItems = report.truncatedIDs + report.malformedTransactions

        return VStack(alignment: .leading, spacing: 14) {
            // Header row
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(p.accentSoft)
                        .frame(width: 22, height: 22)
                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.accent)
                }

                Text("BinScope")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(p.textPrimary)

                Text(screenAnswer ? "Screen evidence" : (guideAnswer ? "EWM guide" : answeredModel.shortTitle))
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(p.textSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(p.surfaceElevated, in: Capsule())

                Text(screenAnswer ? "OCR observation" : "Unverified hypothesis")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(p.textTertiary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(p.surfaceElevated.opacity(0.6), in: Capsule())

                // Grounding badge (shown when run completes so partial tokens don't false-alarm)
                if running == nil {
                    if report.isClean {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 10))
                            Text(report.verifiedIDs.isEmpty ? "No ID compared" : "IDs match text")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .foregroundStyle(p.accent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(p.accentSoft, in: Capsule())
                        .help(report.verifiedIDs.isEmpty ? "No unverified or malformed references detected." : "Verified against evidence: \(report.verifiedIDs.joined(separator: ", "))")
                    } else {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 10))
                            Text("Check references")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .foregroundStyle(p.amber)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(p.amberSoft, in: Capsule())
                    }
                }

                Spacer()
            }

            // Flagged references warning when grounding fails
            if running == nil && !report.isClean && !flaggedItems.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11.5))
                        .foregroundStyle(p.amber)
                        .padding(.top, 1)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Verify these references against your SAP screen:")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(p.textPrimary)
                        Text(flaggedItems.joined(separator: "  ·  "))
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(p.amber)
                            .textSelection(.enabled)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(p.amberSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(p.amber.opacity(0.25), lineWidth: 1))
            }

            if running == nil && !screenAnswer {
                let related = searchKnowledge(submittedQuestion+" "+evidence, entries: knowledgeEntries())
                if !related.isEmpty {
                    DisclosureGroup {
                        ForEach(related, id: \.url) { source in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(source.kind).font(.caption).foregroundStyle(p.textSecondary)
                                if let url = URL(string: source.url) { Link(source.title, destination: url).font(.subheadline) }
                                Text(source.summary).font(.caption).foregroundStyle(p.textSecondary)
                            }.padding(.vertical, 5)
                        }
                    } label: {
                        Label("Relevant local SAP references (not live evidence)", systemImage: "books.vertical")
                            .font(.system(size: 12, weight: .medium))
                    }.padding(10).background(p.surfaceElevated,in:RoundedRectangle(cornerRadius:8))
                }
            }

            // Body: structured 3-block editorial layout or fallback raw text
            if let s = structured {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Observed")
                            .eyebrowStyle(p.textTertiary)
                        Text(s.observed)
                            .font(.system(size: 14))
                            .lineSpacing(4)
                            .foregroundStyle(p.textPrimary)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Possible cause")
                            .eyebrowStyle(p.textTertiary)
                        Text(s.possibleCause)
                            .font(.system(size: 14))
                            .lineSpacing(4)
                            .foregroundStyle(p.textPrimary)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack(alignment: .top, spacing: 12) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(p.accent)
                            .frame(width: 3)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Next check")
                                .eyebrowStyle(p.accent)
                            Text(s.nextCheck)
                                .font(.system(size: 14))
                                .lineSpacing(4)
                                .foregroundStyle(p.textPrimary)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(p.border, lineWidth: 1))
                }
            } else {
                Text(answer)
                    .font(.system(size: 14))
                    .lineSpacing(4)
                    .foregroundStyle(p.textPrimary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Action row
            HStack(spacing: 4) {
                Button {
                    copyToPasteboard(answer)
                    copiedAnswer = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                        copiedAnswer = false
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: copiedAnswer ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 11, weight: .medium))
                        Text(copiedAnswer ? "Copied" : "Copy")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(copiedAnswer ? p.accent : p.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 6)

                Button {
                    isSpeaking = true
                    audio.say(answer)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "speaker.wave.2")
                            .font(.system(size: 11, weight: .medium))
                        Text("Read aloud")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(p.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 6)
                .disabled(running != nil)
                .opacity(running != nil ? 0.45 : 1)

                if isSpeaking {
                    Button {
                        audio.stop()
                        isSpeaking = false
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "speaker.slash")
                                .font(.system(size: 11, weight: .medium))
                            Text("Stop speaking")
                                .font(.system(size: 11.5, weight: .medium))
                        }
                        .foregroundStyle(p.rose)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .hoverSurface(p.surfaceHover, radius: 6)
                }

                Spacer()
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Floating Bottom Composer

    private var floatingComposer: some View {
        let canSend = !(question + evidence).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return VStack(spacing: 0) {
            // Context chip bar
            HStack(spacing: 7) {
                if !evidence.isEmpty {
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) { evidenceExpanded.toggle() }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: origin == "Training example" ? "sparkles" : "doc.text.fill")
                                .font(.system(size: 10))
                            Text("\(origin) · \(evidenceLineCount)L")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(origin == "Training example" ? p.amber : p.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(origin == "Training example" ? p.amberSoft : p.accentSoft, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("Toggle evidence card")
                } else {
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            showManualEvidence.toggle()
                            if showManualEvidence { evidenceExpanded = true }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: showManualEvidence ? "minus.circle" : "plus.circle")
                                .font(.system(size: 10.5))
                            Text(showManualEvidence ? "Hide evidence box" : "Add evidence")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(p.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(p.surfaceElevated, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                if hasVerifiedNotes {
                    Button {
                        includeNotes.toggle()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: includeNotes ? "checkmark.circle.fill" : "bookmark")
                                .font(.system(size: 10))
                            Text("Verified notes")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(includeNotes ? p.accent : p.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(includeNotes ? p.accentSoft : p.surfaceElevated, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("Include saved verified solutions for this workflow")
                }

                if !target.isEmpty && !evidence.isEmpty {
                    let ok = targetMatchesEvidence(evidence, target)
                    HStack(spacing: 4) {
                        Circle().fill(ok ? p.accent : p.amber).frame(width: 5, height: 5)
                        Text(target)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(p.textSecondary)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(p.surfaceElevated, in: Capsule())
                }

                Spacer()

                if !evidence.isEmpty {
                    Text(flow.transaction)
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(p.textTertiary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 6)

            // Prompt input
            TextField("Ask about the evidence or describe an EWM issue…", text: $question, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .lineSpacing(3)
                .lineLimit(1...5)
                .foregroundStyle(p.textPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .onSubmit { ask() }

            // Toolbar
            HStack(spacing: 3) {
                composerIconButton("macwindow", tip: "Read Native SAP") { listWindows() }
                composerIconButton("photo", tip: "Open screenshot") { showFile = true }
                composerIconButton("camera", tip: "Read EWM label text with the camera") { cameraConfirm = true }
                composerIconButton("doc.text", tip: "Paste SAP evidence") {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        showManualEvidence = true
                        evidenceExpanded = true
                    }
                }
                composerIconButton("sparkles", tip: "Try training example") {
                    clear()
                    origin = "Training example"
                    evidence = flow.sample
                    evidenceExpanded = true
                }

                Spacer()

                Button {
                    if audio.listening {
                        audio.stop()
                    } else {
                        audio.start { question = $0 }
                    }
                } label: {
                    Image(systemName: audio.listening ? "stop.circle.fill" : "mic.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(audio.listening ? p.rose : p.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(audio.listening ? p.roseSoft : .clear, in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .hoverSurface(p.surfaceHover, radius: 15, active: audio.listening)
                .help("Dictate in English using on-device speech recognition")

                if running != nil {
                    Button {
                        stop()
                        notice = "Stopped. No SAP actions were sent."
                    } label: {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(p.rose, in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Stop analysis (⌘.)")
                } else {
                    Button {
                        ask()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(canSend ? p.accentInk : p.textTertiary)
                            .frame(width: 30, height: 30)
                            .background(canSend ? p.accent : p.surfaceElevated, in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!canSend)
                    .help("Analyze locally")
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 4)
            .padding(.bottom, 10)
        }
        .background(p.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(p.border, lineWidth: 1))
        .shadow(color: p.composerShadow, radius: 14, y: 4)
    }

    private func composerIconButton(_ icon: String, tip: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(p.textSecondary)
                .frame(width: 30, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverSurface(p.surfaceHover, radius: 7)
        .help(tip)
    }

    // MARK: - Right Checks Inspector

    private var checksInspector: some View {
        let total = max(1, flow.checks.count)
        let ratio = Double(checked.count) / Double(total)

        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Display-only checks")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(p.textPrimary)
                    Spacer()
                    Text("\(checked.count)/\(flow.checks.count)")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(checked.count == flow.checks.count && !flow.checks.isEmpty ? p.accent : p.textSecondary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(p.borderSubtle)
                        Capsule()
                            .fill(p.accent)
                            .frame(width: max(0, geo.size.width * ratio))
                            .animation(.easeInOut(duration: 0.25), value: checked.count)
                    }
                }
                .frame(height: 4)

                if checked.count == flow.checks.count && !flow.checks.isEmpty {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11))
                        Text("All checks reviewed")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .foregroundStyle(p.accent)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 15)
            .padding(.bottom, 12)

            Rectangle().fill(p.borderSubtle).frame(height: 1)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    ForEach(flow.checks.indices, id: \.self) { i in
                        let done = checked.contains(i)
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                if done { checked.remove(i) } else { checked.insert(i) }
                            }
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                ZStack {
                                    Circle()
                                        .fill(done ? p.accent : .clear)
                                        .frame(width: 17, height: 17)
                                    Circle()
                                        .stroke(done ? p.accent : p.border, lineWidth: 1.5)
                                        .frame(width: 17, height: 17)
                                    if done {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 9.5, weight: .bold))
                                            .foregroundStyle(p.accentInk)
                                    }
                                }
                                .padding(.top, 2)

                                Text(flow.checks[i])
                                    .font(.system(size: 12.5))
                                    .lineSpacing(3)
                                    .foregroundStyle(done ? p.textSecondary : p.textPrimary)
                                    .opacity(done ? 0.65 : 1.0)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)

                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .hoverSurface(p.surfaceHover, radius: 8)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
            }

            Rectangle().fill(p.borderSubtle).frame(height: 1)

            Text("Verify SAP system, client, and warehouse before acting. No clicks, keystrokes, or postings are sent.")
                .font(.system(size: 11.5))
                .lineSpacing(2.5)
                .foregroundStyle(p.textTertiary)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
        }
    }

    // MARK: - Case Notes View

    private var memoryCanvas: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                if !notice.isEmpty || !audio.issue.isEmpty {
                    noticeBanner
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Local memory")
                        .eyebrowStyle(p.textTertiary)
                    Text("\(flow.name) · Case notes")
                        .font(.system(size: 22, weight: .semibold))
                        .tracking(-0.2)
                    Text("Stored only on this Mac. Omit business identifiers and personal data. Verified solutions can inform future local answers.")
                        .font(.system(size: 13))
                        .foregroundStyle(p.textSecondary)
                        .lineSpacing(3)
                }

                // Composer card
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 6) {
                        ForEach(["Verified solution", "Failure to retest", "Retest passed"], id: \.self) { option in
                            let selected = kind == option
                            let tint = kindColor(option)
                            Button {
                                kind = option
                            } label: {
                                Text(option)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(selected ? tint : p.textSecondary)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(selected ? tint.opacity(0.14) : p.surfaceElevated, in: Capsule())
                                    .overlay(Capsule().stroke(selected ? tint.opacity(0.35) : p.borderSubtle, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }

                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $note)
                            .font(.system(size: 13.5))
                            .lineSpacing(3)
                            .foregroundStyle(p.textPrimary)
                            .scrollContentBackground(.hidden)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(height: 98)

                        if note.isEmpty {
                            Text("Summarize the finding, verification steps, or outcome for \(flow.name)…")
                                .font(.system(size: 13.5))
                                .foregroundStyle(p.textTertiary)
                                .padding(.horizontal, 15)
                                .padding(.vertical, 10)
                                .allowsHitTesting(false)
                        }
                    }
                    .background(p.surfaceElevated.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(p.borderSubtle, lineWidth: 1))

                    HStack {
                        Text("Workflow: \(flow.transaction)")
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(p.textTertiary)
                        Spacer()
                        let disabled = note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        Button {
                            if save([Lesson(flow: flow.id, kind: kind, note: note, date: Date())] + lessons) {
                                note = ""
                            }
                        } label: {
                            Text("Save on this Mac")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(disabled ? p.textTertiary : p.accentInk)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(disabled ? p.surfaceElevated : p.accent, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(disabled)
                    }
                }
                .padding(16)
                .background(p.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(p.border, lineWidth: 1))
                .shadow(color: p.cardShadow, radius: 6, y: 2)

                // Saved notes list
                if local.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 22))
                            .foregroundStyle(p.textTertiary)
                        Text("No notes saved for \(flow.name)")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(p.textSecondary)
                        Text("Record verified solutions or failed retests above to build local memory.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(p.textTertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                    .background(p.surface.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(p.borderSubtle, lineWidth: 1))
                } else {
                    VStack(spacing: 10) {
                        ForEach(local) { item in
                            let tint = kindColor(item.kind)
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 8) {
                                    Text(item.kind)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(tint)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(tint.opacity(0.13), in: Capsule())

                                    Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(p.textTertiary)

                                    Spacer()

                                    Button {
                                        copyToPasteboard(item.note)
                                        copiedNoteID = item.id
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                                            if copiedNoteID == item.id { copiedNoteID = nil }
                                        }
                                    } label: {
                                        Image(systemName: copiedNoteID == item.id ? "checkmark" : "doc.on.doc")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(copiedNoteID == item.id ? p.accent : p.textSecondary)
                                            .frame(width: 26, height: 26)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .hoverSurface(p.surfaceHover, radius: 6)
                                    .help("Copy note")

                                    Button {
                                        showDelete = item
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(p.textSecondary)
                                            .frame(width: 26, height: 26)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .hoverSurface(p.roseSoft, radius: 6)
                                    .help("Delete note")
                                }

                                Text(item.note)
                                    .font(.system(size: 13.5))
                                    .lineSpacing(3.5)
                                    .foregroundStyle(p.textPrimary)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(p.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(p.border, lineWidth: 1))
                        }
                    }
                }
            }
            .frame(maxWidth: 760, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
    }

    private func kindColor(_ k: String) -> Color {
        if k == "Failure to retest" { return p.amber }
        return p.accent
    }

    // MARK: - Permissions View

    private var permissionsCanvas: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                if !notice.isEmpty || !audio.issue.isEmpty {
                    noticeBanner
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Policy preview")
                        .eyebrowStyle(p.textTertiary)
                    Text("SAP permissions")
                        .font(.system(size: 22, weight: .semibold))
                        .tracking(-0.2)
                    Text("This preview assumes an authorized task and a verified active window. Selecting a system never enables live execution.")
                        .font(.system(size: 13))
                        .foregroundStyle(p.textSecondary)
                        .lineSpacing(3)
                }

                // Policy Matrix Card
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Approval rules")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(p.textPrimary)
                        Spacer()
                    }

                    // Landscape pill selector
                    HStack(spacing: 4) {
                        ForEach(Landscape.allCases, id: \.self) { item in
                            let selected = env == item
                            Button {
                                env = item
                            } label: {
                                Text(item.rawValue)
                                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? p.textPrimary : p.textSecondary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .frame(maxWidth: .infinity)
                                    .background(selected ? p.surface : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(selected ? p.border : .clear, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(spacing: 0) {
                        ForEach(Operation.allCases, id: \.self) { op in
                            let decision = decide(env, op, authorized: true, focused: true, physicalEvidence: true)
                            let tint = decisionColor(decision)
                            Rectangle().fill(p.borderSubtle).frame(height: 1)
                            HStack {
                                Text(op.rawValue)
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(p.textPrimary)
                                Spacer()
                                Text(decision.rawValue)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(tint)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 3.5)
                                    .background(tint.opacity(0.13), in: Capsule())
                            }
                            .padding(.vertical, 10)
                        }
                    }

                    Text("A physical confirmation also requires evidence that the work was completed. A disconnect or uncertain result blocks repeat submissions until verified.")
                        .font(.system(size: 12))
                        .foregroundStyle(p.textTertiary)
                        .lineSpacing(3)
                }
                .padding(16)
                .background(p.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(p.border, lineWidth: 1))
                .shadow(color: p.cardShadow, radius: 6, y: 2)

                VStack(alignment:.leading,spacing:10) {
                    Text("Read-only monitor navigation").font(.headline)
                    Text("Isolated monitor • Expand Documents • TST/100/1010")
                    Button("Open isolated control window") {LocalMonitorWindow.shared.open()}
                    Picker("Test condition",selection:$navigationFault) {
                        ForEach(["None","Focus lost","Other window","Other session","Other warehouse","Unsupported screen","Expired","Missing readback"],id:\.self){Text($0)}
                    }
                    HStack {
                        Button("Preview Expand Documents") {monitorNavigation.prepare()}
                        Button("Run display step") {
                            var observed=monitorNavigation.screen
                            switch navigationFault {
                            case "Focus lost": observed.focused=false
                            case "Other window": observed = .init(session:observed.session,window:UUID(),scope:observed.scope)
                            case "Other session": observed = .init(session:UUID(),window:observed.window,scope:observed.scope)
                            case "Other warehouse": observed = .init(session:observed.session,window:observed.window,scope:.init(system:"TST",client:"100",warehouse:"1011"))
                            case "Unsupported screen": observed.monitorTreeVisible=false
                            default: break
                            }
                            monitorNavigation.run(observed:observed,now:navigationFault=="Expired" ? Date().addingTimeInterval(31) : Date(),suppressReadback:navigationFault=="Missing readback")
                        }.disabled(monitorNavigation.preview == nil)
                        Button("Stop display step") {monitorNavigation.stop()}
                        Button("Reset monitor") {monitorNavigation=MockMonitorNavigation()}
                    }
                    Text(monitorNavigation.status)
                    Text("Documents \(monitorNavigation.screen.documentsExpanded ? "expanded" : "collapsed") · navigation actions \(monitorNavigation.dispatches)")
                }.padding(16)

                nativeDiscoveryCard

                AutonomousPolicyCard(
                    p: p,
                    fault: $autoFault,
                    forbiddenInput: $autoForbiddenInput,
                    runner: $autoRunner,
                    provider: autoProvider,
                    status: $autoStatus,
                    approvedStepID: $autoApprovedStepID,
                    auditTrail: $auditTrail
                )

                syntheticWorkflowCard

                // Queue Retry Simulator Card
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Queue retry simulator")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(p.textPrimary)
                        Text("Training data only. Test what happens if a remote session changes after approval.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(p.textSecondary)
                    }

                    Text("ISOLATED MOCK • state: "+mockSession.record.state+" · writes: "+String(mockSession.record.writes)+" · ack: "+(mockSession.record.acknowledgement ? "received" : "none"))
                        .font(.system(size:12,design:.monospaced)).foregroundStyle(p.textPrimary)
                    HStack {
                        Button("Reset training fixture") {
                            mockSession=MockOperatorSession()
                            trialPreview=nil
                            trialApproved=false
                            trialLog=""
                        }.buttonStyle(.bordered)
                        Button("Recheck mock acknowledgement") {
                            mockSession.reconcile(deliverAcknowledgement:true)
                            trialLog=mockSession.log.joined(separator:"\n")
                        }.buttonStyle(.bordered).disabled(mockSession.attempt == nil)
                    }
                    Toggle("Mock downstream acknowledgement arrives immediately",isOn:$mockAcknowledgement)
                    VStack(alignment:.leading,spacing:7) {
                        Text("Plan from a training request").font(.system(size:13,weight:.semibold))
                        TextField("Investigate the blocked mock queue and prepare a retry preview",text:$trainingQuestion)
                            .textFieldStyle(.roundedBorder)
                        Button("Prepare mock plan") {
                            let plan=planMockQueue(question:trainingQuestion,session:mockSession,landscape:env)
                            trialApproved=false
                            trialPreview=plan.preview
                            trainingPlan=plan.summary
                            trialLog=""
                        }.buttonStyle(.bordered)
                        if !trainingPlan.isEmpty {
                            Text(trainingPlan).font(.system(size:12)).foregroundStyle(p.textSecondary).fixedSize(horizontal:false,vertical:true)
                        }
                    }
                    .onChange(of:trainingQuestion) { _, _ in trialPreview=nil;trialApproved=false;trainingPlan="" }
                    Button("Preview isolated sample action") {
                        trialPreview=mockSession.preview(env)
                        trialApproved=false
                        trialLog=trialPreview == nil ? "Blocked • mock already attempted. Reconcile or reset synthetic fixture." : ""
                    }
                    .buttonStyle(.bordered)
                    if let preview=trialPreview {
                        Text("SIMULATION ONLY • "+preview.text)
                            .font(.system(size:12,design:.monospaced))
                            .foregroundStyle(p.textSecondary)
                            .fixedSize(horizontal:false,vertical:true)
                        Text("Preview expires after 90 seconds. It cannot grant live SAP access.").font(.caption).foregroundStyle(p.textSecondary)
                    }
                    VStack(spacing: 10) {
                        Toggle("Approve the exact preview (simulation only)", isOn: $trialApproved).disabled(trialPreview == nil)
                        Toggle("SAP is in focus", isOn: $trialFocus)
                        Toggle("Switch client before the action", isOn: $trialMismatch)
                    }
                    .toggleStyle(.switch)
                    .font(.system(size: 13))
                    .foregroundStyle(p.textPrimary)

                    HStack {
                        Button {
                            guard let preview=trialPreview else {trialLog="Blocked • preview the sample action first.";return}
                            mockSession.execute(preview,env:env,approved:trialApproved,focused:trialFocus,mismatch:trialMismatch,acknowledge:mockAcknowledgement)
                            trialLog=mockSession.log.joined(separator:"\n")
                            trialPreview=nil
                            trialApproved=false
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 10.5))
                                Text("Run simulation")
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            .foregroundStyle(p.accentInk)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(p.accent, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }

                    if !trialLog.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Audit trace")
                                .eyebrowStyle(p.textTertiary)
                            Text(trialLog)
                                .font(.system(size: 12, design: .monospaced))
                                .lineSpacing(4)
                                .foregroundStyle(p.textPrimary)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(12)
                        .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(p.borderSubtle, lineWidth: 1))
                    }
                }
                .padding(16)
                .background(p.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(p.border, lineWidth: 1))
                .shadow(color: p.cardShadow, radius: 6, y: 2)
                .onChange(of: env) { _, _ in trialLog = ""; trialApproved = false; trialPreview=nil }
                .onChange(of: trialApproved) { _, _ in if trialPreview != nil { trialLog = "" } }
                .onChange(of: trialFocus) { _, _ in trialLog = ""; trialApproved=false }
                .onChange(of: trialMismatch) { _, _ in trialLog = ""; trialApproved=false }
            }
            .frame(maxWidth: 760, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
        }
    }

    private var syntheticWorkflowCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Supervised workflow lab · simulation only").font(.headline).foregroundStyle(p.textPrimary)
            Text("No live SAP input. Prepare, approve one exact action, run once, independently verify, and stop on disagreement.").font(.caption).foregroundStyle(p.textSecondary)
            Text("State: "+syntheticWorkflow.phase.rawValue+" · writes: "+String(syntheticWorkflow.writes)).font(.system(.body,design:.monospaced))
            Picker("Test condition",selection:$workflowFault) {
                ForEach(["None","Wrong window","Focus lost","Stale reading","Missing acknowledgement"],id:\.self){Text($0)}
            }
            HStack {
                Button("Read and plan") {
                    let now=Date()
                    syntheticWorkflow.plan(observation:syntheticWorkflow.observe(at:now),landscape:env,at:now)
                }.disabled(syntheticWorkflow.phase != .idle)
                Button("Approve exact action") {
                    if let preview=syntheticWorkflow.preview {syntheticWorkflow.authorize(exact:preview,at:Date())}
                }.disabled(syntheticWorkflow.phase != .planned)
                Button("Run once") {
                    let now=Date()
                    let o=syntheticWorkflow.observe(at:now)
                    let fresh=WorkflowObservation(key:o.key,session:o.session,window:workflowFault=="Wrong window" ? UUID() : o.window,state:o.state,focused:workflowFault != "Focus lost",supported:o.supported,observedAt:workflowFault=="Stale reading" ? now.addingTimeInterval(-11) : now)
                    if syntheticWorkflow.dispatch(observation:fresh,at:now) {
                        if workflowFault != "Missing acknowledgement" {syntheticWorkflow.acknowledge()}
                        let readAt=Date()
                        syntheticWorkflow.verify(observation:syntheticWorkflow.observe(at:readAt),at:readAt)
                    }
                }.disabled(syntheticWorkflow.phase != .approved)
            }
            if let preview=syntheticWorkflow.preview {Text(preview.text).font(.caption).textSelection(.enabled)}
            HStack {
                Button("Stop") {syntheticWorkflow.stop(at:Date())}
                Button("Reconcile only") {
                    syntheticWorkflow.acknowledge()
                    let now=Date()
                    syntheticWorkflow.verify(observation:syntheticWorkflow.observe(at:now),at:now)
                }.disabled(syntheticWorkflow.phase != .uncertain)
                Button("Reset synthetic lab") {syntheticWorkflow=SyntheticWorkflow();workflowFault="None"}
            }
            ForEach(syntheticWorkflow.audit,id:\.sequence) { event in
                Text(String(event.sequence)+". "+event.timestamp.formatted(date:.omitted,time:.standard)+" · "+event.phase.rawValue+" · "+event.detail)
                    .font(.system(size:11,design:.monospaced)).textSelection(.enabled)
            }
        }.padding(16)
        .onChange(of:env) { _, _ in if syntheticWorkflow.phase != .idle {syntheticWorkflow.stop(at:Date())} }
    }

    private var nativeDiscoveryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Native SAP evidence review (offline)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(p.textPrimary)
                Text("Paste unapproved discovery or heading output. Historical structural evidence only; never enables actions or connects to SAP.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(p.textSecondary)
            }
            HStack(spacing: 8) {
                TextField("System (e.g. A4H)", text: $nativeSystem)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 150)
                TextField("Client (e.g. 100)", text: $nativeClient)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 140)
                TextField("Warehouse (e.g. LW01)", text: $nativeWarehouse)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 170)
            }
            TextEditor(text: $nativeInput)
                .font(.system(size: 12, design: .monospaced))
                .scrollContentBackground(.hidden)
                .padding(6)
                .frame(height: 112)
                .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(p.border, lineWidth: 1))
            HStack(spacing: 10) {
                Button("Review read-only evidence") {
                    let expected = MonitorScope(
                        system: nativeSystem.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
                        client: nativeClient.trimmingCharacters(in: .whitespacesAndNewlines),
                        warehouse: nativeWarehouse.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                    )
                    nativeReview = reviewNativeEvidence(nativeInput, expected: expected)
                }
                .buttonStyle(.borderedProminent)
                Button("Clear") {
                    nativeSystem = ""
                    nativeClient = ""
                    nativeWarehouse = ""
                    nativeInput = ""
                    nativeReview = nil
                }
                .buttonStyle(.bordered)
            }
            if let review = nativeReview {
                nativeDiscoveryResult(review)
            }
        }
        .padding(16)
        .background(p.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(p.border, lineWidth: 1))
        .shadow(color: p.cardShadow, radius: 6, y: 2)
        .onChange(of: nativeInput) { _, _ in nativeReview = nil }
        .onChange(of: nativeSystem) { _, _ in nativeReview = nil }
        .onChange(of: nativeClient) { _, _ in nativeReview = nil }
        .onChange(of: nativeWarehouse) { _, _ in nativeReview = nil }
    }

    @ViewBuilder
    private func nativeDiscoveryResult(_ review: NativeDiscoveryReview) -> some View {
        switch review {
        case .verifiedReadOnly(let c, let summary):
            let details = [
                "session_id: " + c.sessionID,
                "window_id: " + c.windowID,
                "tree_id: " + c.treeID,
                "node_key: " + c.nodeKey,
                "expanded: " + String(c.expanded) + "  •  expandable: " + String(c.expandable)
            ].joined(separator: "\n")
            VStack(alignment: .leading, spacing: 6) {
                Text(summary)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(p.accent)
                    .textSelection(.enabled)
                Text(details)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(p.textPrimary)
                    .textSelection(.enabled)
                Text("Read-only · Candidate remains unapproved for actions")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(p.textSecondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.accentSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        case .verifiedHeadings(let snapshot):
            nativeHeadingResult(snapshot)
        case .blocked(let reason):
            Text("Blocked • " + reason)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(p.rose)
                .textSelection(.enabled)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(p.rose.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }


    private func nativeHeadingResult(_ snapshot: NativeHeadingSnapshot) -> some View {
        let cross = crossCheckNativeHeadings(snapshot, workflow: nativeHeadingWorkflow)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Verified historical structure · A4H/100/LW01")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(p.accent)
            Text("Folders: " + String(snapshot.folders) + "  •  Other nodes: " + String(snapshot.otherNodes) + "  •  Allowlisted: " + String(snapshot.headings.count))
                .font(.system(size: 12.5))
            Text(snapshot.headings.isEmpty ? "No allowlisted headings in this snapshot." : snapshot.headings.joined(separator: "  ·  "))
                .font(.system(size: 12, weight: .medium))
                .textSelection(.enabled)
            Picker("Display workflow", selection: $nativeHeadingWorkflow) {
                ForEach(flows) { f in Text(f.name).tag(f.id) }
            }
            Text("Confirmed structural hints: " + (cross.confirmed.isEmpty ? "None" : cross.confirmed.joined(separator: ", ")))
                .font(.system(size: 12))
                .foregroundStyle(p.accent)
            Text("Not verified in pasted snapshot: " + (cross.unconfirmed.isEmpty ? "No additional mapped headings" : cross.unconfirmed.joined(separator: ", ")))
                .font(.system(size: 12))
                .foregroundStyle(p.textSecondary)
            Text("Manually verify in /SCWM/MON. Historical pasted metadata · unapproved for actions · no foreground-handle check.")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(p.textSecondary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(p.accentSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func decisionColor(_ decision: Decision) -> Color {
        switch decision {
        case .read, .scoped: return p.accent
        case .ask, .restricted: return p.amber
        case .deny: return p.rose
        }
    }

    // MARK: - Window Chooser Sheet

    private var windowChooserSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "macwindow")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(p.accent)
                    .frame(width: 32, height: 32)
                    .background(p.accentSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text("Choose a native SAP session")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(p.textPrimary)
            }

            Text("Show only the intended signed-in native SAP session. Hide passwords, unrelated apps and notifications. BinScope reads one frame locally and discards the image.")
                .font(.system(size: 12.5))
                .foregroundStyle(p.textSecondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Toggle("Follow the active native SAP session for up to 2 minutes", isOn: $watchMode)
                .font(.system(size: 12.5))
                .toggleStyle(.switch)

            if watchMode {
                Text("Switch to the selected window within 8 seconds. Only the latest two text readings are compared. Return to BinScope to pause. Stop if private content is expected.")
                    .font(.system(size: 12))
                    .foregroundStyle(p.amber)
                    .lineSpacing(2.5)
                    .padding(10)
                    .background(p.amberSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 6) {
                ForEach(windows, id: \.windowID) { w in
                    Button {
                        choose = false
                        if watchMode { follow(w.windowID) } else { scan(w.windowID) }
                    } label: {
                        HStack(spacing: 9) {
                            Image(systemName: "rectangle.on.rectangle")
                                .font(.system(size: 12))
                                .foregroundStyle(p.accent)
                            Text(w.title ?? "Window \(w.windowID)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(p.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.textTertiary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(p.borderSubtle, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack {
                Spacer()
                Button("Cancel") { choose = false }
                    .keyboardShortcut(.cancelAction)
            }
        }
        .padding(22)
        .frame(width: 440)
        .background(p.canvas)
    }

    // MARK: - Helpers & Actions

    private func copyToPasteboard(_ text: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
    }

    @discardableResult func save(_ list: [Lesson]) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: storage.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            try JSONEncoder().encode(list).write(to: storage, options: .atomic)
            lessons = list
            return true
        } catch {
            notice = error.localizedDescription
            return false
        }
    }

    func stop() {
        importedVision=nil
        includeImportedImage=false
        LocalMonitorWindow.shared.stop()
        if syntheticWorkflow.phase != .idle { syntheticWorkflow.stop(at:Date()) }
        if monitorNavigation.preview != nil {monitorNavigation.stop()}
        if var r = autoRunner, !r.stopped {
            r.stop()
            autoRunner = r
            autoApprovedStepID = nil
            autoStatus = "Stopped. Preview cleared."
            auditTrail.record(phase: .stop, verdict: "STOPPED", message: "Global Stop cleared autonomous preview.")
        }
        nativeReview = nil
        capturedText=nil
        capturedAt=nil
        if running != nil && !answer.isEmpty { answer = "" }
        watching = false
        key = UUID()
        running?.cancel()
        running = nil
        audio.stop()
        isSpeaking = false
        choose = false
    }

    func clear() {
        readPath=ReadPath()
        timeline.clear()
        auditTrail.clear()
        lastRows=[]
        lastRowEvidence=""
        lastChannels=[]
        autoRunner=nil
        autoApprovedStepID=nil
        autoStatus=""
        autoProvider=IsolatedMockSAPProvider()
        autoFault = .none
        syntheticWorkflow=SyntheticWorkflow()
        workflowFault="None"
        trialPreview=nil
        trialApproved=false
        mockSession=MockOperatorSession()
        trainingQuestion=""
        trainingPlan=""
        trialLog=""
        capturedText=nil
        capturedAt=nil
        intendedSystem=""
        intendedClient=""
        intendedWarehouse=""
        nativeSystem=""
        nativeClient=""
        nativeWarehouse=""
        nativeInput=""
        nativeReview=nil
        screenAnswer=false
        stop()
        target = ""
        includeNotes = false
        trace = Trace()
        evidence = ""
        question = ""
        submittedQuestion = ""
        answer = ""
        note = ""
        checked = []
        origin = "Manual entry"
        notice = ""
        audio.issue = ""
        showManualEvidence = false
        evidenceExpanded = true
        copiedAnswer = false
    }

    func job(_ work: @escaping @MainActor () async throws -> () -> Void) {
        stop()
        notice = ""
        let id = key
        running = Task { @MainActor in
            do {
                let finish = try await work()
                guard key == id else { return }
                running = nil
                finish()
            } catch {
                if key == id {
                    answer = ""
                    running = nil
                    notice = error.localizedDescription
                }
            }
        }
    }

    func ask() {
        guard running == nil, !(question + evidence).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard target.isEmpty || targetMatchesEvidence(evidence, target) else {
            notice = "The ID is missing or not uniquely verified in this reading. Isolate the intended object and check leading zeros."
            return
        }
        let q = question
        submittedQuestion = q
        question = ""
        answer = ""
        copiedAnswer = false
        guideAnswer = false
        screenAnswer = false
        let selectedModel=chosenModel
        let attached=includeImportedImage && chosenModel != .fast ? importedVision : nil
        do {
            if let route=try specialistRoute(flow,evidence:evidence,question:q,target:target),route.route == .policy || attached == nil {
                notice=""
                screenAnswer=route.route == .exactScreen
                guideAnswer=route.route != .exactScreen
                answer=route.answer
                recordDiagnosis(source:route.route.rawValue,text:route.answer)
                return
            }
        } catch {notice=error.localizedDescription;return}
        let selectedID = target
        if includeImportedImage && (attached?.eligible(model:resolvedModel(selectedModel,question:q,hasImage:true),currentEvidence:evidence,target:selectedID) != true) {
            notice="Imported image is unavailable or does not match the current reviewed OCR. Re-import a clean single-document image."
            return
        }
        let ev = evidence
        let f = flow
        let n = includeNotes ? local.filter { $0.kind == "Verified solution" }.prefix(3).map(\.note).joined(separator: "\n") : ""
        job {
            let run = key
            let result = try await analyze(f, evidence: ev, question: q, notes: n, target: selectedID,model:selectedModel,image:attached,routeUpdate: { actual in if run == key { answeredModel=actual } }) { partial in
                if run == key { answer = partial }
            }
            return {
                answer = result
                recordDiagnosis(source: answeredModel.shortTitle+" (local)", text: result)
            }
        }
    }

    func listWindows() {
        guard CGPreflightScreenCaptureAccess() else {
            CGRequestScreenCaptureAccess()
            notice = "Allow Screen Recording for BinScope in System Settings, then reopen it. You can also import a screenshot."
            return
        }
        job {
            let inventory = try await Input.windowInventory()
            return {
                windows = inventory.eligible
                choose = !inventory.eligible.isEmpty
                notice = inventory.diagnostic
            }
        }
    }

    func camera() {
        clear()
        job {
            let image = try await CameraFrame().read()
            let lines = try await Task.detached { try recognize(image) }.value
            return { accept(lines, "Camera text") }
        }
    }

    private func recordDiagnosis(source: String, text: String) {
        let snap = SAPEvidenceSnapshot.extract(evidence, rows: currentRows,validatedSpatialChannels:currentChannels)
        if let parsed = parseStructuredAnswer(text) {
            timeline.append(source: source, snapshot: snap, breakdown: DiagnosisBreakdown.from(parsed, snapshot: snap))
        }
    }

    func follow(_ id: CGWindowID) {
        clear()
        watching = true
        let session = key
        notice = "Bring the selected SAP window to the front within 8 seconds."
        auditTrail.record(phase: .preflight, verdict: "WAITING", message: "Waiting for selected native SAP session (window \(id)) to focus.")
        running = Task { @MainActor in
            defer {
                if key == session {
                    running = nil
                    watching = false
                }
            }
            do {
                for _ in 0..<40 {
                    if activeWindow(id) { break }
                    try await Task.sleep(nanoseconds: 200_000_000)
                }
                var pinnedTitle: String? = nil
                var pinnedPID: pid_t? = nil
                var lastFingerprint: ScopedFrameKey? = nil
                var skippedFrames = 0
                let until = Date().addingTimeInterval(120)
                while Date() < until {
                    try Task.checkCancellation()
                    guard activeWindow(id, expectedTitle: pinnedTitle, expectedPID: pinnedPID) else {
                        auditTrail.record(phase: .halt, verdict: "PAUSED", message: "Selected native SAP session lost focus or identity changed.")
                        throw LocalFailure("Observation paused because the selected native SAP window is no longer active or its identity changed.")
                    }
                    let outcome = try await Input.scanIfChanged(id, pinnedTitle: pinnedTitle, pinnedPID: pinnedPID, previousFingerprint: lastFingerprint)
                    try Task.checkCancellation()
                    switch outcome {
                    case .unchanged(let fp):
                        lastFingerprint = fp
                        skippedFrames += 1
                    case .captured(let lines, let rows, let identity, let title, let pid, let fp, let channels):
                        if pinnedTitle == nil {
                            pinnedTitle = title
                            pinnedPID = pid
                            auditTrail.record(phase: .preflight, verdict: "PINNED", scope: "\(identity.system)/\(identity.client)", message: "Pinned native session '\(title)' (PID \(pid)).")
                        }
                        lastFingerprint = fp
                        guard key == session, activeWindow(id, expectedTitle: pinnedTitle, expectedPID: pinnedPID) else {
                            auditTrail.record(phase: .halt, verdict: "PAUSED", message: "Session changed during capture; reading discarded.")
                            throw LocalFailure("Observation paused after a window change.")
                        }
                        let text = rows.map(\.text).joined(separator: "\n")
                        if trace.update(text) || channels != lastChannels {
                            accept(lines, "SAP observation", rows: rows,channels:channels)
                            checked = []
                            let skipNote = skippedFrames > 0 ? " (skipped \(skippedFrames) static frame\(skippedFrames == 1 ? "" : "s"))" : ""
                            notice = "Following the selected SAP window\(skipNote). Review extracted text before analysis."
                            auditTrail.record(phase: .readback, verdict: "CAPTURED", scope: "\(identity.system)/\(identity.client)", message: "New frame captured\(skipNote).")
                            skippedFrames = 0
                        }
                    }
                    try await Task.sleep(nanoseconds: 1_800_000_000)
                }
                notice = "Two-minute session ended. Review the last reading."
                auditTrail.record(phase: .stop, verdict: "ENDED", message: "Two-minute follow window ended.")
            } catch {
                if key == session { notice = error.localizedDescription }
            }
        }
    }

    func scan(_ id: CGWindowID) {
        clear()
        job {
            let outcome = try await Input.scanIfChanged(id, pinnedTitle: nil, pinnedPID: nil, previousFingerprint: nil)
            guard case .captured(let lines, let rows, let identity, let title, let pid, _, let channels) = outcome else {
                throw LocalFailure("No readable capture produced.")
            }
            return {
                auditTrail.record(phase: .readback, verdict: "CAPTURED", scope: "\(identity.system)/\(identity.client)", message: "Single frame captured from '\(title)' (PID \(pid)).")
                accept(lines, "Native SAP Logon Access", rows: rows,channels:channels)
            }
        }
    }

    func loadFile(_ url: URL) {
        clear()
        job {
            let result = try await Task.detached { () throws -> ([Line],Data?) in
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let im = CGImageSourceCreateThumbnailAtIndex(
                        src, 0,
                        [
                            kCGImageSourceCreateThumbnailFromImageAlways: true,
                            kCGImageSourceCreateThumbnailWithTransform: true,
                            kCGImageSourceThumbnailMaxPixelSize: 3500
                        ] as CFDictionary
                      ) else {
                    throw LocalFailure("Image unavailable.")
                }
                let lines=try recognize(im)
                // Encode a small image without imported file metadata. Do not save or persist it.
                let vision=CGImageSourceCreateThumbnailAtIndex(src,0,[
                    kCGImageSourceCreateThumbnailFromImageAlways:true,
                    kCGImageSourceCreateThumbnailWithTransform:true,
                    kCGImageSourceThumbnailMaxPixelSize:1200
                ] as CFDictionary)
                let bytes=vision.flatMap{NSBitmapImageRep(cgImage:$0).representation(using:.jpeg,properties:[.compressionFactor:0.75])}
                return (lines,bytes)
            }.value
            return {
                accept(result.0,"Imported image")
                if let data=result.1 {
                    let potential=LocalVisionAttachment(data:data,evidence:evidence)
                    if potential.eligible(model:.deep,currentEvidence:evidence,target:""){importedVision=potential}
                }
                includeImportedImage=false
            }
        }
    }

    func accept(_ lines: [Line], _ source: String, rows: [OCRRow]? = nil,channels: [CommunicationChannelRow]? = nil) {
        let uiStart=ProcessInfo.processInfo.systemUptime
        defer{PerformanceMetrics.shared.elapsed(.uiApply,since:uiStart)}
        let resolvedRows = rows ?? reconstructRows(lines)
        lastRows = resolvedRows
        origin = source
        evidence = resolvedRows.map(\.text).filter { !$0.isEmpty }.joined(separator: "\n")
        lastRowEvidence=evidence
        lastChannels=channels ?? parseCommunicationChannels(rows:resolvedRows)
        evidenceExpanded = true
        showManualEvidence = false
        notice = lines.isEmpty ? "No text detected." : "Review the extracted text, especially document numbers, quantities and units, before analysis."
        let snap = SAPEvidenceSnapshot.extract(evidence, rows: resolvedRows,validatedSpatialChannels:lastChannels)
        if !evidence.isEmpty {
            let obs = "Captured \(snap.display.rawValue) (\(source))."
            timeline.append(
                source: source,
                snapshot: snap,
                breakdown: DiagnosisBreakdown(
                    observed: obs,
                    hypothesis: "Pending diagnostic analysis — no cause assumed from capture alone.",
                    rootCauseEvidence: "Unverified.",
                    proposedNextCheck: "Review extracted fields and ask a targeted read-only question."
                )
            )
        }
        if source=="Native SAP Logon Access" || source=="SAP observation" {
            capturedText=evidence
            capturedAt=Date()
            let display=SAPDisplay.identify(evidence)
            readPath.see(display)
            if [.home, .selection, .monitor, .warehouseTask, .slg1, .se37, .spro, .dialog].contains(display) {return}
        }
        if let i = suggest(evidence) { topic = i }
    }
}

private struct StarterCardView: View {
    let p: Palette
    let icon: String
    let title: String
    let subtitle: String
    let action: () -> Void
    @LocalState private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(p.accent)
                    .frame(width: 30, height: 30)
                    .background(p.accentSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(p.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(p.textSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 106, alignment: .topLeading)
            .background(hovering ? p.surfaceElevated : p.surface, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(hovering ? p.accent.opacity(0.35) : p.border, lineWidth: 1)
            )
            .shadow(color: p.cardShadow, radius: hovering ? 9 : 6, y: 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeInOut(duration: 0.14), value: hovering)
    }
}


// MARK: - Grounded Entity Badges, Evidence Timeline & Autonomous Policy Card

private struct EntityBadgesStrip: View {
    let p: Palette
    let snapshot: SAPEvidenceSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !snapshot.badgeItems.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(snapshot.badgeItems.enumerated()), id: \.offset) { _, item in
                            HStack(spacing: 4) {
                                Text(item.label)
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(p.textTertiary)
                                Text(item.value)
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(p.accent)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(p.accentSoft, in: Capsule())
                        }
                    }
                }
            }
            if !snapshot.communicationChannels.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Row-aligned channel table (OCR geometry)")
                        .eyebrowStyle(p.textTertiary)
                    ForEach(Array(snapshot.communicationChannels.enumerated()), id: \.offset) { _, ch in
                        let stopText = ch.stopped == true ? "STOP=X (OCR)" : ch.stopped == false ? "STOP=explicit NO (OCR)" : "STOP=uncertain"
                        VStack(alignment:.leading,spacing:2) {
                            Text("\(ch.plc)/\(ch.channel) • \(ch.status ?? "status?") • \(stopText)")
                                .font(.system(size: 11, design: .monospaced))
                            if ch.inkEvidence != .unavailable {
                                Text(ch.inkEvidence.rawValue).font(.caption2)
                            }
                        }.foregroundStyle(ch.stopped == nil ? p.amber : p.textSecondary)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

private struct EvidenceTimelineSection: View {
    let p: Palette
    let timeline: EvidenceTimeline

    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(timeline.entries.reversed()) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(entry.timestamp.formatted(date: .omitted, time: .standard))
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(p.textTertiary)
                            Text(entry.screen.rawValue)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(p.accent)
                            Text(entry.scopeSummary)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(p.textSecondary)
                            Spacer()
                            Text(entry.source)
                                .font(.system(size: 10))
                                .foregroundStyle(p.textTertiary)
                        }
                        Text("Observed: " + entry.observed)
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.textPrimary)
                        Text("Hypothesis: " + entry.hypothesis)
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.textSecondary)
                        Text("Root-cause evidence: " + entry.rootCauseEvidence)
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.amber)
                        Text("Next check: " + entry.proposedNextCheck)
                            .font(.system(size: 11.5))
                            .foregroundStyle(p.textSecondary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
            .padding(.top, 8)
        } label: {
            Label("Local evidence timeline (\(timeline.entries.count))", systemImage: "clock.arrow.circlepath")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(p.textPrimary)
        }
        .padding(12)
        .background(p.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(p.border, lineWidth: 1))
    }
}

private struct AutonomousPolicyCard: View {
    let p: Palette
    @Binding var fault: MockSAPFault
    @Binding var forbiddenInput: String
    @Binding var runner: AutonomousStepRunner?
    let provider: IsolatedMockSAPProvider
    @Binding var status: String
    @Binding var approvedStepID: UUID?
    @Binding var auditTrail: AuditTrail

    private func buildSamplePlan() -> AutonomousPlan {
        let now = Date()
        let steps = [
            AutonomousStep(
                sequence: 1,
                action: .expandTreeNode,
                targetControl: provider.visibleControls[0],
                expectedScreen: .monitor,
                expectedPostScreen: .monitor,
                description: "Expand Documents node in isolated synthetic A4H/100/LW01 monitor."
            ),
            AutonomousStep(
                sequence: 2,
                action: .openLinkedTelegramView,
                targetControl: provider.visibleControls[2],
                expectedScreen: .monitor,
                expectedPostScreen: .monitor,
                description: "Open linked display-only Telegram view for WT 151 in mock."
            )
        ]
        return AutonomousPlan(
            scope: provider.scope,
            landscape: .dev,
            sessionTitle: provider.sessionTitle,
            ownerPID: provider.ownerPID,
            windowID: provider.windowID,
            createdAt: now,
            ttlSeconds: 30,
            steps: steps
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Autonomous policy engine & audit trail (isolated mock)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(p.textPrimary)
                Text("Offline candidate. Display-only typed planner uses a synthetic A4H/100/LW01 fixture. Preview and approve one action, then execute and independently verify. Live SAP dispatch is disabled.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(p.textSecondary)
            }

            HStack(spacing: 8) {
                TextField("Test forbidden-action guard (e.g. confirm WT 151, mass retry)", text: $forbiddenInput)
                    .textFieldStyle(.roundedBorder)
                let match = AutonomousPolicyEngine.forbiddenMatch(in: forbiddenInput)
                Text(match.map { "BLOCKED: \($0.rawValue)" } ?? (forbiddenInput.isEmpty ? "Ready" : "No hard-block keyword"))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(match != nil ? p.rose : p.textSecondary)
            }

            Picker("Fault condition", selection: $fault) {
                ForEach(MockSAPFault.allCases, id: \.self) { f in Text(f.rawValue).tag(f) }
            }

            HStack(spacing: 8) {
                Button("Dry-run preview") {
                    provider.fault = fault
                    // A new plan is created only initially. Later steps need their own preview.
                    var r = runner ?? AutonomousStepRunner(plan: buildSamplePlan())
                    switch r.dryRun(observation: provider.observe()) {
                    case .success(let preview):
                        status = preview
                        approvedStepID = nil
                    case .failure(let err):
                        status = "Blocked • \(err.message)"
                        approvedStepID = nil
                    }
                    runner = r
                    if let last = r.audit.events.last {
                        auditTrail.record(phase: last.phase, verdict: last.verdict, scope: last.scope, controlID: last.controlID, message: last.message)
                    }
                }
                .buttonStyle(.bordered)

                Button("Approve exact preview") {
                    guard var r = runner, let exact = r.pendingPreview else {status="Preview required.";return}
                    if r.authorize(exact) {
                        approvedStepID = exact.step.id
                        status = r.dryRunPreview + "\nAPPROVED • one step only; expires with this observed state."
                    } else {
                        approvedStepID = nil
                        status = "Approval blocked; generate a fresh preview."
                    }
                    runner = r
                }
                .buttonStyle(.bordered)
                .disabled(runner?.pendingPreview == nil || runner?.hasExactApproval == true)

                Button("Run 1 approved display step") {
                    guard var r = runner else { status = "Run Dry-run preview first."; return }
                    provider.fault = fault
                    let res = r.executeNextStep(provider: provider, approvedStepID: approvedStepID)
                    switch res {
                    case .verified(_, _, let msg):
                        status = msg
                        approvedStepID = nil
                        if r.plan.steps.indices.contains(r.nextIndex) {status += "\nPrepare and approve the next step separately."}
                    case .blocked(let reason):
                        status = "Blocked • \(reason)"
                        approvedStepID = nil
                    case .unverified(_, let reason):
                        status = "Halted (Unverified) • \(reason)"
                        approvedStepID = nil
                    }
                    runner = r
                    if let last = r.audit.events.last {
                        auditTrail.record(phase: last.phase, verdict: last.verdict, scope: last.scope, controlID: last.controlID, message: last.message)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(runner == nil || approvedStepID == nil || runner?.hasExactApproval != true)

                Button("Stop") {
                    if var r = runner {
                        r.stop()
                        runner = r
                    }
                    approvedStepID = nil
                    status = "Stopped. Autonomous preview cleared."
                    auditTrail.record(phase: .stop, verdict: "STOPPED", message: "Operator stopped isolated autonomous runner.")
                }
                .buttonStyle(.bordered)
            }

            Button("Reset isolated display lab") {
                provider.reset()
                runner=nil
                approvedStepID=nil
                status="Synthetic fixture reset. No SAP session accessed."
                auditTrail.clear()
            }.buttonStyle(.bordered)
            Text("Live AX capability: not yet verified. The offline readiness assessor requires two bounded matching metadata observations of the exact A4H/100/LW01 window; no permissions are requested and no live probe runs in this build.")
                .font(.caption).foregroundStyle(p.textSecondary)
            if !status.isEmpty {
                Text(status)
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(p.textPrimary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(p.surfaceElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            if !auditTrail.events.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Redacted audit trail (latest \(min(8, auditTrail.events.count)))")
                        .eyebrowStyle(p.textTertiary)
                    ForEach(auditTrail.events.suffix(8).reversed()) { evt in
                        Text("#\(evt.seq) [\(evt.phase.rawValue):\(evt.verdict)] \(evt.scope) • \(evt.controlID) — \(evt.message)")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(p.textSecondary)
                            .lineLimit(2)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(p.surfaceElevated.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(16)
        .background(p.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(p.border, lineWidth: 1))
        .shadow(color: p.cardShadow, radius: 6, y: 2)
    }
}
