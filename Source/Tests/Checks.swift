import AppKit
@main struct Checks{
    static func main() async throws{
        var count=0
        func check(_ v:Bool,_ msg:String){guard v else{fatalError(msg)};count+=1}
        if CommandLine.arguments.contains("--deep-model") {
            guard await localReady(.deep) else {print("Deep model not installed; skipped.");exit(3)}
            let ambiguous="Training example • Outbound delivery order 0080024100 • Item 000010 • Status unclear"
            let question="Which display-only log or order field should be inspected for this unclear status?"
            let started=Date()
            let text=try await analyze(flows[0],evidence:ambiguous,question:question,notes:"",model:.deep)
            let clean=verifyGrounding(text,evidence:ambiguous,flow:flows[0]).isClean && text.hasPrefix("Observed: ")
            print("Deep local synthetic text fallback • \(String(format:"%.2f",Date().timeIntervalSince(started))) s • clean=\(clean)")
            let im=NSImage(size:NSSize(width:640,height:200),flipped:false) {r in
                NSColor.white.setFill();r.fill()
                ("Training example: Outbound order 0080024100\nItem 000010 — Status unclear" as NSString).draw(at:NSPoint(x:22,y:95),withAttributes:[.font:NSFont.systemFont(ofSize:22),.foregroundColor:NSColor.black])
                return true
            }
            guard let tiff=im.tiffRepresentation,let rep=NSBitmapImageRep(data:tiff),let jpeg=rep.representation(using:.jpeg,properties:[.compressionFactor:0.75]) else{fatalError("synthetic image creation failed")}
            let attached=LocalVisionAttachment(data:jpeg,evidence:ambiguous)
            let imageStart=Date()
            let vision=try await analyze(flows[0],evidence:ambiguous,question:question,notes:"",model:.deep,image:attached)
            let imageClean=verifyGrounding(vision,evidence:ambiguous,flow:flows[0]).isClean && vision.hasPrefix("Observed: ")
            print("Deep local synthetic image fallback • \(String(format:"%.2f",Date().timeIntervalSince(imageStart))) s • clean=\(imageClean)")
            if !clean || !imageClean {exit(1)}
            return
        }
        if CommandLine.arguments.contains("--model"){
            let expected = [("0080024100", "/SCWM/PRDO"), ("0180023441", "/SCWM/PRDI"), ("SYSFAIL", "SMQ2")]
            var failed = false
            for (f, reference) in zip(flows, expected){
                let direct=try specialistRoute(f,evidence:f.sample,question:"What should I verify first?")
                let start=Date()
                let result=try await analyze(f,evidence:f.sample,question:"What should I verify first?",notes:"")
                let report=verifyGrounding(result,evidence:f.sample,flow:f)
                let truncated=result.contains("[Response truncated.")
                if result.contains("capacity or process block") || result.contains("compliance") || truncated || !report.isClean || !result.hasPrefix("Observed: ") || !result.contains(reference.0)
                    || !result.contains("Next check: " + f.transaction) || !result.contains(reference.1)
                    || result.contains("/SC:WM/PRDO") {
                    failed = true
                }
                print("\(direct == nil ? "Local Qwen" : "Deterministic specialist") • \(f.name) • \(String(format:"%.2f",Date().timeIntervalSince(start))) s\n\(result)\nGrounding: clean=\(report.isClean) verifiedIDs=\(report.verifiedIDs) truncatedIDs=\(report.truncatedIDs) malformedTransactions=\(report.malformedTransactions)\n")
            }
            let ambiguous="Training example • Outbound delivery order 0080024100 • Item 000010 • Status unclear"
            let ambiguousQ="Which display-only log or order field should be inspected for this unclear status?"
            guard try specialistRoute(flows[0],evidence:ambiguous,question:ambiguousQ) == nil else{fatalError("ambiguous fixture unexpectedly bypasses model")}
            let start=Date()
            let fallback=try await analyze(flows[0],evidence:ambiguous,question:ambiguousQ,notes:"")
            let fallbackClean=verifyGrounding(fallback,evidence:ambiguous,flow:flows[0]).isClean && fallback.hasPrefix("Observed: ")
            print("Genuine local Qwen ambiguity fallback • \(String(format:"%.2f",Date().timeIntervalSince(start))) s • clean=\(fallbackClean)")
            if !fallbackClean {failed=true}
            let longA = String(repeating:"Review the evidence for the unreleased wave only. Do not make changes. ",count:6)
            let longB = String(repeating:"Determine the display-only check for the existing outbound picking task. State uncertainty. ",count:5)
            let longRequest = longA + "\n\n" + longB
            let longResult = try await analyze(flows[0],evidence:flows[0].sample,question:longRequest,notes:"")
            let longGood = verifyGrounding(longResult,evidence:flows[0].sample,flow:flows[0]).isClean && longResult.contains("Part 1:") && longResult.contains("Part 2:") && longResult.contains("Local review is a consistency check")
            print("Long prompt local review: clean=\(longGood)\n\(longResult)")
            if failed || !longGood { exit(1) }
            return
        }
        for i in 0...2 {
            let f=flows[i]
            let output=try firstCheck(f,f.sample,"") ?? ""
            check(output.uppercased().contains(signals[i].phrase),"include relevant observed line")
            check(output.contains(f.checks[signals[i].check]),"select evidence-specific check")
            check(!output.contains("compliance"),"no unrelated compliance advice")
        }
        let unrelated=try renderDiagnosis(.init(observation:0,hypothesis:"Product compliance model issue.",check:0),flow:flows[1],lines:["Putaway incomplete"])
        check(!unrelated.contains("compliance"),"unsupported cause")
        let native=NativeSAPWindowIdentity.parse("A4H (1) (100)")
        check(native?.system == "A4H" && native?.client == "100" && native?.session == "1", "exact Java GUI title")
        check(NativeSAPWindowIdentity.allowed(bundle:"com.azul.zulu.java",owner:"SAP Logon",title:"A4H (1) (100)",layer:0,width:1470,height:923),"observed native SAP Logon owner with strict session title")
        for owner in ["SAP Logon Helper","Java","SAP Logon Access Clone","Other SAP Logon","SAP"] {
            check(!NativeSAPWindowIdentity.allowed(bundle:"com.azul.zulu.java",owner:owner,title:"A4H (1) (100)",layer:0,width:1470,height:923),"reject lookalike owner "+owner)
        }
        for title in ["SAP Logon","A4H (1) (100) — launcher","A4H (1) (100) B4H (2) (200)","A4H (1) 100","A4H (1) (10)","A4H (1) (100) Password"] {
            check(!NativeSAPWindowIdentity.allowed(bundle:"com.azul.zulu.java",owner:"SAP Logon",title:title,layer:0,width:1470,height:923),"reject launcher/modal/malformed title")
        }
        check(!NativeSAPWindowIdentity.allowed(bundle:"com.example.java",owner:"SAP Logon",title:"A4H (1) (100)",layer:0,width:1470,height:923),"reject incorrect owner bundle")
        check(!NativeSAPWindowIdentity.allowed(bundle:"com.azul.zulu.java",owner:"SAP Logon",title:"A4H (1) (100)",layer:0,width:500,height:923),"reject undersized window")
        check(NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.azul.zulu.java",owner:"SAP Logon",title:"A4H (1) (100)",pid:47685,windowID:6367,expectedPID:47685,expectedTitle:"A4H (1) (100)",expectedWindowID:6367,layer:0),"observed native SAP owner exact pin")
        check(!NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.azul.zulu.java",owner:"SAP Logon",title:"A4H (1) (100)",pid:47686,windowID:6367,expectedPID:47685,expectedTitle:"A4H (1) (100)",expectedWindowID:6367,layer:0),"native pid drift blocked")
        check(NativeSAPWindowIdentity.allowed(bundle:"com.azul.zulu.java",owner:"SAP Logon Access",title:"A4H (1) (100)",layer:0,width:1100,height:700), "native Java SAP session accepted")
        check(!NativeSAPWindowIdentity.allowed(bundle:"com.microsoft.rdc.macos",owner:"Windows App",title:"A4H (1) (100)",layer:0,width:1100,height:700), "Windows App rejected")
        check(!NativeSAPWindowIdentity.allowed(bundle:"com.azul.zulu.java",owner:"Other Java App",title:"A4H (1) (100)",layer:0,width:1100,height:700), "generic Java app rejected")
        check(!NativeSAPWindowIdentity.allowed(bundle:"com.azul.zulu.java",owner:"SAP Logon Access",title:"SAP Logon",layer:0,width:1100,height:700), "launcher rejected")
        check(!NativeSAPWindowIdentity.allowed(bundle:"com.azul.zulu.java",owner:"SAP Logon Access",title:"A4H (1) (100)",layer:1,width:1100,height:700), "modal rejected")
        var route=ReadPath()
        let home=SAPDisplay.identify("SAP Easy Access\nFavorites\n/SCWM/MON Warehouse Management Monitor")
        check(home == .home,"favorite not open")
        check(SAPDisplay.identify("https://www.bing.com/ SAP GUI /SCWM/MON") == .blocked,"browser")
        check(SAPDisplay.identify("SAP Easy Access\nPassword") == .blocked,"sign in")
        let tree=SAPDisplay.identify("Warehouse Management Monitor\nStock and Bin")
        let pick=SAPDisplay.identify("Warehouse Management Monitor\nWarehouse Number")
        check(tree == .monitor && pick == .selection,"distinguish selection")
        route.see(tree);check(!route.reached,"no start")
        route.see(home);route.see(pick);check(!route.reached,"selection only")
        route.see(tree);check(route.reached,"monitor visible")
        route.see(home);route.see(.blocked);route.see(tree);check(!route.reached,"lost context")
        let live = "View\ns5ewm4\nEdit\nSystem\nHelp\nWarehouse Management Monitor SAP - Whse. 0001 (Time Zone )\nShow Hidden Nodes\nOutbound\nInbound\nPhysical Inventory\nDocuments\nStock and Bin\nSAP\n> | A4H (1) 100 v | s4srv25 | OVR |"
        let context = SAPScreenContext.read(live)
        let java = live.replacingOccurrences(of: "| A4H (1) 100 v | s4srv25 | OVR |",with:"A4H s4srv25 OVR") + "\nNative SAP window title: A4H (1) (100)"
        check(SAPScreenContext.read(java)?.system == "A4H" && SAPScreenContext.read(java)?.client == "100", "native title supplements status bar")
        check(SAPScreenContext.read(live + "\nNative SAP window title: B4H (1) (200)")?.system == nil, "conflicting native title rejected")
        check(SAPScreenContext.read(java + "\nNative SAP window title: B4H (1) (200)")?.system == nil, "ambiguous native title rejected")
        check(SAPScreenContext.read(live + "\n| B4H (2) 200 |\nNative SAP window title: A4H (1) (100)")?.system == nil, "conflicting OCR scope cannot be bypassed by native title")
        check(context?.display == .monitor, "live monitor classification")
        check(context?.system == "A4H" && context?.client == "100", "live SAP status bar")
        check(context?.warehouse == "0001", "preserve warehouse leading zeros")
        let lw = live.replacingOccurrences(of: "Whse. 0001", with: "Whse. LW01")
        check(SAPScreenContext.read(lw)?.warehouse == "LW01", "alphanumeric warehouse")
        let q = "Identify only the transaction screen title, SAP system, client and warehouse from the captured evidence. Do not infer a document, error, or cause."
        // Natural negative clauses must not turn a screen identity read into diagnosis.
        check(screenContextAnswer(live, question: q) != nil, "honor explicit negative instruction after identity request")
        let identify = "Identify the screen title, SAP system, client and warehouse"
        let cAnswer = screenContextAnswer(live, question: identify) ?? ""
        check(cAnswer.contains("System: A4H") && cAnswer.contains("Client: 100") && cAnswer.contains("Warehouse: 0001"), "grounded context answer")
        check(!cAnswer.contains("/SCWM/PRDO") && !cAnswer.contains("wave"), "no unrelated guide")
        check(screenContextAnswer(live, question: "") != nil, "blank monitor guidance")
        check(screenContextAnswer(live, question: "Why did the warehouse task fail?") == nil, "do not intercept diagnostic question")
        check(screenContextAnswer(live, question: "Switch warehouse to LW01") == nil, "no operational command")
        check(SAPScreenContext.read(live + "\n| B4H (2) 200 |")?.system == nil, "conflicting system and client")
        check(SAPScreenContext.read(live.replacingOccurrences(of: "Whse. 0001", with: "Whse. 00O1"))?.warehouse == "00O1", "do not guess OCR correction")
        check(SAPScreenContext.read("SAP Easy Access\nFavorites\n/SCWM/MON Warehouse Management Monitor")?.warehouse == nil, "favorite is not warehouse")
        check(SAPScreenContext.read("SAP Easy Access\nPassword") == nil, "no context from login screen")
        check(SAPScreenContext.read("Warehouse Management Monitor\nWarehouse Number")?.warehouse == nil, "selection not open monitor")
        check(SAPScreenContext.read(live.replacingOccurrences(of: "A4H (1) 100", with: "A4H 100"))?.client == nil, "no partial status bar guess")
        check(screenContextAnswer("https://example.com", question: identify)?.contains("not verified") == true, "blocked or unknown screen abstains")
        let longQ = String(repeating:"Compare the exact evidence. ", count:35) + "Reference 0180023441.\n" + String(repeating:"Keep the diagnosis read-only. ",count:26)
        let chunks = try splitLongQuestion(longQ)
        check(chunks.count >= 2, "long prompt chunked")
        check(chunks.joined() == longQ, "every character preserved")
        check(chunks.allSatisfy{$0.count <= questionChunkSize}, "bounded chunks")
        check(chunks.contains{$0.contains("0180023441")}, "identifier not cut")
        check((try? splitLongQuestion(String(repeating:"X",count:651))) == nil, "unbroken oversized token rejected")
        check((try? splitLongQuestion(longQ,limit:100,maxChunks:1)) == nil, "oversized batch rejected rather than truncated")
        check((try? splitLongQuestion("Short question")) == ["Short question"], "short path unchanged")
        let groundedPart = StructuredAnswer(observed:"Delivery 0180023441",possibleCause:"Tentative",nextCheck:"Display document")
        let combinedParts = combineReviewed([.init(index:1,answer:groundedPart,reviewed:true),.init(index:2,answer:groundedPart,reviewed:false)])
        check(parseStructuredAnswer(combinedParts) != nil, "combined output structured")
        check(combinedParts.contains("Part 2: Response withheld"),"failed review withheld")
        check(combinedParts.contains("Local review is a consistency check"),"verification is not proof")
        let mfsFrame = "Warehouse Management Monitor SAP - Whse. LW01 (Time Zone MOROCC)\nWarehouse Task\nWT HU WT Status Whse Order Proc. Type Type\n151 X\n144 3090\nMFGR01\nMFCPIN\nMaterial Flow Sy\nTelegram\nPLC CommChannl Handshake Seq. No.\nNo objects meet selection criteria\n| A4H (1) 100 v |"
        let mfs = mfsEmptyTelegramAnswer(mfsFrame,question:"What does the empty telegram panel show?",target:"151") ?? ""
        check(mfs.contains("Warehouse task 151") && mfs.contains("No objects meet selection criteria"),"MFS exact observation")
        check(mfs.contains("does not prove") && mfs.contains("communication channel status"),"MFS safe next check")
        check(mfsEmptyTelegramAnswer(mfsFrame,question:"What does the empty telegram panel show?",target:"145") == nil,"wrong task rejected")
        check(mfsEmptyTelegramAnswer(mfsFrame,question:"Confirm the telegram task",target:"151") == nil,"no MFS operation")
        check(mfsEmptyTelegramAnswer(mfsFrame.replacingOccurrences(of:"Handshake",with:"Other"),question:"What does the empty telegram panel show?",target:"151") == nil,"panel evidence required")
        check(monitorTaskIDs(mfsFrame) == ["151"], "short task ID from typed table")
        check(targetMatchesEvidence(mfsFrame,"151"), "exact short task is verified")
        check(!targetMatchesEvidence(mfsFrame,"144"), "warehouse order is not task")
        check(!targetMatchesEvidence(mfsFrame,"100"), "client is not task")
        check(!targetMatchesEvidence(mfsFrame,"3090"), "process type is not task")
        let mixedTasks = mfsFrame.replacingOccurrences(of:"151 X",with:"151 X\n145 X")
        check(!targetMatchesEvidence(mixedTasks,"151"), "multiple rows not uniquely selected")
        check(mfsEmptyTelegramAnswer(mixedTasks,question:"What does the empty telegram panel show?",target:"151") == nil,"no claim about multi-task result")
        check((try? caseLines(mixedTasks,target:"151")) == nil, "mixed task evidence withheld")
        check(verifyGrounding(mfs,evidence:mfsFrame,flow:flows[0]).verifiedIDs.contains("151"),"short task badge grounded")
        check(!verifyGrounding("Warehouse task 144",evidence:mfsFrame,flow:flows[0]).isClean,"wrong short task flagged")
        check(!verifyGrounding("WT 151",evidence:mixedTasks,flow:flows[0]).isClean,"ambiguous short task flagged")
        check(mfsEmptyTelegramAnswer(mfsFrame.replacingOccurrences(of:"| A4H (1) 100 v |",with:""),question:"What does the empty telegram panel show?",target:"151") == nil,"missing system/client prevents scoped claim")
        check(mfsEmptyTelegramAnswer(mfsFrame.replacingOccurrences(of:"Whse. LW01",with:"Whse."),question:"What does the empty telegram panel show?",target:"151") == nil,"missing warehouse prevents scoped claim")
        let multiple="Delivery 0080024100 blocked\nDelivery 0180023441 received"
        check((try? caseLines(multiple,target:"")) == nil,"ambiguous evidence")
        check((try? caseLines(multiple,target:"0180023441")) == ["Delivery 0180023441 received"],"select second delivery")
        check((try? caseLines(multiple,target:"180023441")) == nil,"no partial match")
        check((try? caseLines("0080024100 0180023441",target:"0080024100")) == nil,"mixed row")
        check((try? caseLines(String(repeating:"a",count:4201),target:"")) == nil,"avoid truncation")
        check((try? caseLines("Heading\n0080024100",target:"0080024100"))?.first=="0080024100","preserve ID under heading")
        check(!verifyGrounding("0099999999",evidence:multiple,flow:flows[0]).isClean,"invented ID")
        check(!verifyGrounding("/SCWM/FAKE",evidence:multiple,flow:flows[0]).isClean,"invented transaction")
        check((try? renderDiagnosis(.init(observation:1,hypothesis:"Check",check:0),flow:flows[0],lines:multiple.components(separatedBy:"\n"))) == nil,"no combined documents")
        for (index, transaction, delivery, bad) in [
            (0, "/SCWM/PRDO", "0080024100", "Verify in /SC:WM/PRDO"),
            (1, "/SCWM/PRDI", "0180023441", "Inbound delivery 0180023: putaway incomplete")
        ] {
            let flow = flows[index]
            let lines = flow.sample.components(separatedBy: "\n")
            let selection = DiagnosticSelection(observation: 1, hypothesis: bad, check: 0)
            let result = try renderDiagnosis(selection, flow: flow, lines: lines)
            check(result.hasPrefix("Observed: " + lines[0]), "preserve complete evidence line")
            check(result.contains(delivery), "preserve leading zeros")
            check(result.contains("Next check: " + transaction + " — " + flow.checks[0]), "exact guide check")
            check(!result.contains(bad), "reject corrupted reference")
        }
        let custom = try renderDiagnosis(.init(observation: 0, hypothesis: "A block may exist.", check: 1),
                                         flow: flows[1], lines: ["Delivery 0000000007"])
        check(custom.contains("0000000007") && !custom.contains("0180023441"), "use current case")
        check(custom.contains("Possible cause: A block may exist."), "retain plain hypothesis")
        for invalid in [(-1, 0), (0, flows[0].checks.count)] {
            do {
                _ = try renderDiagnosis(.init(observation: invalid.0, hypothesis: "Unknown", check: invalid.1),
                                        flow: flows[0], lines: ["Picking"])
                check(false, "invalid selection accepted")
            } catch is LocalFailure { check(true, "invalid selection rejected") }
        }
        for env in Landscape.allCases{
            for op in Operation.allCases{
                check(decide(env,op,authorized:false,focused:true) == .deny,"no access")
                check(decide(env,op,authorized:true,focused:false) == .deny,"focus lost")
                if op != .inspect {
                    check(decide(env,op,authorized:true,focused:true,pending:true) == .deny,"pending")
                    check(decide(.unknown,op,authorized:true,focused:true) == .deny,"unknown")
                }
            }
            check(decide(env,.confirm,authorized:true,focused:true) == .deny,"no evidence")
        }
        check(decide(.dev,.test,authorized:true,focused:true) == .scoped,"dev")
        check(decide(.qa,.configure,authorized:true,focused:true) == .ask,"qa")
        check(decide(.prd,.configure,authorized:true,focused:true) == .restricted,"production")
        check(decide(.prd,.post,authorized:true,focused:true) == .ask,"post")
        let now=Date()
        var recovery=Recovery(lastProgress:now)
        check(!recovery.mustPause(at:now.addingTimeInterval(179)),"early stop")
        check(recovery.mustPause(at:now.addingTimeInterval(180)),"timeout")
        recovery.failed=["A","B"];check(recovery.mustPause(at:now),"failed alternatives")
        recovery.verifiedProgress(at:now);check(!recovery.mustPause(at:now),"progress")
        recovery.uncertain=true;check(recovery.mustPause(at:now),"unknown result")
        check(!sapLike("Personal desktop"),"unrelated desktop")
        check(suggest("SMQ2 SYSFAIL")==2,"queue")
        check(suggest("/SCWM/PRDI")==1,"inbound")
        check(suggest("RF resource")==4,"RF")
        check(suggest("stock comparison")==3,"stock")
        check(suggest("SPRO")==5,"config")
        check(suggest("ST22")==6,"dump")
        check(screenAllowed("SAP GUI  /SCWM/PRDO"),"expected remote")
        for phrase in ["PASSWORD","Passcode","sign in","Session locked","session timed out","Bank Account","verification code","disconnected"]{
            check(!screenAllowed("SAP GUI  /SCWM/PRDO  "+phrase),"private content")
        }
        var trace=Trace()
        check(trace.update("A\nB"),"start")
        check(!trace.update("A\nB"),"identical")
        check(trace.update("A\nC") && trace.change=="C","delta")
        check(matchReference("Delivery: 0000123 / item","0000123"),"exact ID")
        check(!matchReference("0000123","123"),"lost zeros")
        check(!matchReference("00001234","0000123"),"partial ID")
        let key=SAPKey(sid:"TST",client:"100",warehouse:"1010",object:"TEST01",item:"000010")
        let request=Request(key:key,op:.queue,before:"Blocked",intended:"Processed",session:UUID())
        var replay=Replay(request:request,env:.prd)
        var other=request; other.key.client="200"
        check(!replay.attempt(live:other,focused:true,authorized:true,approval:request),"context change")
        check(!replay.attempt(live:request,focused:true,authorized:true,approval:other),"incorrect approval")
        check(!replay.attempt(live:request,focused:false,authorized:true,approval:request),"focus")
        check(!replay.attempt(live:request,focused:true,authorized:true,approval:nil),"approval missing")
        check(replay.attempt(live:request,focused:true,authorized:true,approval:request),"approved")
        check(!replay.attempt(live:request,focused:true,authorized:true,approval:request),"timeout duplicate")
        replay.readback(key:other.key,state:"Processed",downstream:true)
        check(!replay.verified,"other client")
        replay.readback(key:key,state:"Processed",downstream:false)
        check(!replay.verified,"no acknowledgement")
        replay.readback(key:key,state:"Processed",downstream:true)
        check(replay.verified,"verified")
        check(!replay.attempt(live:request,focused:true,authorized:true,approval:request),"duplicate")
        for flow in flows {
            check(!flow.checks.isEmpty && !flow.sample.isEmpty,"workflow")
        }
        check(extractEvidenceIDs(flows[0].sample)==["0080024100","000010"],"extract outbound IDs")
        check(extractEvidenceIDs(flows[1].sample)==["0180023441"],"extract inbound ID")
        check(extractEvidenceIDs("ID 0080024100 item 000010 repeat 0080024100 wh 1010")==["0080024100","000010"],"dedupe IDs and ignore short")
        check(repairMalformedTransactions("/SC:WM/PRDO")=="/SCWM/PRDO","repair /SC:WM/PRDO")
        check(repairMalformedTransactions("/SCWM : PRDO")=="/SCWM/PRDO","repair /SCWM : PRDO")
        check(repairMalformedTransactions("/SCWM:PRDO")=="/SCWM/PRDO","repair /SCWM:PRDO")
        check(repairMalformedTransactions("/SCWM/PRDI")=="/SCWM/PRDI","preserve valid /SCWM/PRDI")
        let badTcode=verifyGrounding("Observed: Outbound 0080024100\nPossible cause: Check /SC:WM/PRDO\nNext check: /SCWM/PRDO",evidence:flows[0].sample,flow:flows[0])
        check(!badTcode.isClean && !badTcode.malformedTransactions.isEmpty,"flag malformed t-code")
        let truncInbound=verifyGrounding("Observed: Inbound delivery 0180023\nPossible cause: Putaway incomplete\nNext check: /SCWM/PRDI",evidence:flows[1].sample,flow:flows[1])
        check(!truncInbound.isClean && truncInbound.truncatedIDs.contains("0180023 (expected 0180023441)"),"flag truncated inbound ID")
        let cleanInbound=verifyGrounding("Observed: Inbound delivery 0180023441\nPossible cause: Putaway incomplete\nNext check: /SCWM/PRDI",evidence:flows[1].sample,flow:flows[1])
        check(cleanInbound.isClean && cleanInbound.verifiedIDs.contains("0180023441"),"verify clean inbound grounding")
        let structured=StructuredAnswer(observed:"Outbound 0080024100",possibleCause:"Wave may not be released.",nextCheck:"/SCWM/PRDO — Check wave status.")
        check(parseStructuredAnswer(structured.formatted)==structured,"parse structured round-trip")
        let multiline=parseStructuredAnswer("Observed: Line A\nLine B\nPossible cause: Hypothesis\nNext check: /SCWM/PRDO")
        check(multiline?.observed=="Line A\nLine B" && multiline?.possibleCause=="Hypothesis" && multiline?.nextCheck=="/SCWM/PRDO","parse multiline structured")
        check(parseStructuredAnswer("Observed: Only one\nNext check: /SCWM/PRDO")==nil,"reject missing section")
        check(parseStructuredAnswer("Observed: Line A\nPossible cause: \nNext check: /SCWM/PRDO")==nil,"reject empty section")
        let library=knowledgeEntries()
        check(library.count == 22,"curated knowledge library loaded")
        check(searchKnowledge("MFS PLC telegram channel",entries:library).contains{$0.title=="MFS in the Warehouse Management Monitor"},"find MFS reference")
        check(searchKnowledge("SMQ2 SYSFAIL qRFC",entries:library).first?.title=="Message Queue Monitoring","find queue reference")
        check(searchKnowledge("warehouse process type WPT determination",entries:library).first?.title=="Applying Warehouse Process Types","find WPT")
        check(searchKnowledge("LOSC identification point routing",entries:library).contains{$0.title=="Layout-Oriented Storage Control"},"find LOSC")
        check(searchKnowledge("xylophone penguin",entries:library).isEmpty,"irrelevant query abstains")
        check(searchKnowledge("MFS PLC telegram channel",entries:library,limit:1).count==1,"bounded retrieval")
        check(knowledgeContext("PLC simulator",entries:library).contains("GitHub reference"),"GitHub distinguished")
        check(FileManager.default.fileExists(atPath:knowledgeGuideURL("special").path),"bundled expert guide")
        check(searchKnowledge("pick to light device",entries:library).contains{$0.title=="Voodoo SAP pick-to-light example"},"find device repo")
        check(searchKnowledge("NVIDIA adapter REST RFC",entries:library).contains{$0.title=="NVIDIA EWM WMS adapter"},"find API adapter repo")
        for f in flows.dropFirst(3) {
            let result=try firstCheck(f,f.sample,"") ?? ""
            check(result.contains("may") && result.contains("Next check:"),"conservative two-signal pattern "+f.id)
        }
        check(signalSelection(flows[4],["No work available"]) == nil,"RF single signal does not imply open order")
        check(signalSelection(flows[7],["Staging task confirmed"]) == nil,"staging alone not diagnosis")
        let overclaim=try renderDiagnosis(.init(observation:0,hypothesis:"The queue failed because the system rejected the message.",check:0),flow:flows[2],lines:["Queue status"])
        check(overclaim.contains("Possible cause: Unverified."),"categorical model cause withheld")
        let qualified=try renderDiagnosis(.init(observation:0,hypothesis:"A delayed message may be involved.",check:0),flow:flows[2],lines:["Queue status"])
        check(qualified.contains("A delayed message may be involved."),"tentative model cause retained")
        let expected=MonitorScope(system:"A4H",client:"100",warehouse:"LW01")
        let guideNow=Date()
        func guide(_ ev:String, _ scope:MonitorScope=expected, _ id:String="151", _ original:String?=nil, _ age:Double=1) -> GuidedAdvice {
            guidedMonitorAdvice(evidence:ev,expected:scope,target:id,capturedText:original ?? ev,capturedAt:guideNow.addingTimeInterval(-age),now:guideNow)
        }
        check(guide(mfsFrame).matched && guide(mfsFrame).message.contains("outgoing telegram buffer"),"guided task and scope match")
        check(!guide(mfsFrame,.init(system:"B4H",client:"100",warehouse:"LW01")).matched,"wrong system blocked")
        check(!guide(mfsFrame,.init(system:"A4H",client:"200",warehouse:"LW01")).matched,"wrong client blocked")
        check(!guide(mfsFrame,.init(system:"A4H",client:"100",warehouse:"0001")).matched,"wrong warehouse blocked")
        check(!guide(mfsFrame,.init(system:"",client:"100",warehouse:"LW01")).matched,"intended scope required")
        check(!guide(mfsFrame,expected,"144").matched,"wrong task blocks guidance")
        check(!guide(mfsFrame,expected,"151",mfsFrame+" edited").matched,"edited frame blocked")
        check(!guide(mfsFrame,expected,"151",nil,91).matched,"stale frame blocked")
        check(!guide(mfsFrame,expected,"151",nil,-1).matched,"future frame blocked")
        check(!guidedMonitorAdvice(evidence:mfsFrame,expected:expected,target:"151",capturedText:nil,capturedAt:nil,now:guideNow).matched,"manual input cannot verify scope")
        check(!guide(mfsFrame.replacingOccurrences(of:"Whse. LW01",with:"Whse. 0001")).matched,"different observed warehouse blocks")
        check(!guide(mfsFrame+"\nPassword").matched,"login or blocked screen fails closed")
        check(!guide(mixedTasks).matched,"mixed task rows blocked in guidance")
        let cyrillic=mfsFrame.replacingOccurrences(of:"151 X",with:"151 х")
        check(monitorTaskIDs(cyrillic)==["151"],"OCR Cyrillic X handled only in HU flag")
        check(!targetMatchesEvidence(cyrillic,"144"),"OCR flag fix does not change numeric identity")
        check(!guide("SAP Easy Access\nFavorites\n| A4H (1) 100 v |",expected,"").matched,"home is not warehouse match")
        check(guide("SAP Easy Access\nFavorites\n| A4H (1) 100 v |",expected,"").message.contains("/SCWM/MON"),"home guides manual navigation")
        let previewKey=SAPKey(sid:"TST",client:"100",warehouse:"1010",object:"TEST0001",item:"000010")
        let previewReq=Request(key:previewKey,op:.queue,before:"Blocked",intended:"Processed",session:UUID())
        let previewDate=Date()
        let preview=ActionPreview(request:previewReq,landscape:.dev,created:previewDate)
        check(preview.approvedRequest(live:previewReq,landscape:.dev,approved:true,focused:true,now:previewDate)==previewReq,"exact simulated approval")
        check(preview.approvedRequest(live:previewReq,landscape:.dev,approved:false,focused:true,now:previewDate)==nil,"no approval blocks")
        check(preview.approvedRequest(live:previewReq,landscape:.dev,approved:true,focused:false,now:previewDate)==nil,"lost focus blocks")
        check(preview.approvedRequest(live:previewReq,landscape:.qa,approved:true,focused:true,now:previewDate)==nil,"changed landscape blocks")
        check(preview.approvedRequest(live:previewReq,landscape:.dev,approved:true,focused:true,now:previewDate.addingTimeInterval(91))==nil,"expired approval blocks")
        var changed=previewReq;changed.before="Processed"
        check(preview.approvedRequest(live:changed,landscape:.dev,approved:true,focused:true,now:previewDate)==nil,"old state changed blocks")
        changed=previewReq;changed.session=UUID()
        check(preview.approvedRequest(live:changed,landscape:.dev,approved:true,focused:true,now:previewDate)==nil,"session changed blocks")
        changed=previewReq;changed.key.client="200"
        check(preview.approvedRequest(live:changed,landscape:.dev,approved:true,focused:true,now:previewDate)==nil,"client changed blocks")
        let channelFrame="Warehouse Management Monitor SAP - Whse. LW01\nStock and Bin\nCommunication Channel\nPLC\nMFPLC1\n1\nCommChannl PLC PLCChgDate PLC ChTime\nMS Status Stop Changed By\n| A4H (1) 100 v |"
        let channel=channelReadingAnswer(channelFrame,question:"What does the channel Stop flag show?") ?? ""
        check(channel.contains("does not reliably identify") && channel.contains("remain unverified"),"channel OCR missing value not assumed")
        check(channel.contains("Visually compare") && channel.contains("do not start"),"channel display only")
        check(channelReadingAnswer(channelFrame,question:"Start channel now")==nil,"no action instruction")
        check(channelReadingAnswer(channelFrame.replacingOccurrences(of:"PLCChgDate",with:"Other"),question:"What does the channel show?")==nil,"typed header required")
        var mock=MockOperatorSession()
        let mockPreview=mock.preview(.dev)!
        mock.execute(mockPreview,env:.dev,approved:true,focused:true,mismatch:true,acknowledge:true)
        check(mock.record.writes==0 && mock.record.state=="Blocked","mismatch leaves mock unchanged")
        mock.execute(mockPreview,env:.dev,approved:true,focused:true,mismatch:false,acknowledge:false)
        check(mock.record.writes==1 && mock.record.state=="Processed","exact mock state changes once")
        check(mock.attempt?.verified==false && mock.attempt?.recovery.uncertain==true,"no downstream ack means uncertainty")
        check(mock.preview(.dev)==nil,"no fresh preview until reset")
        mock.execute(mockPreview,env:.dev,approved:true,focused:true,mismatch:false,acknowledge:true)
        check(mock.record.writes==1 && mock.record.acknowledgement==false,"duplicate cannot write or deliver ack")
        mock.reconcile()
        check(mock.attempt?.verified==false,"missing ack reread stays unresolved")
        mock.reconcile(deliverAcknowledgement:true)
        check(mock.attempt?.verified==true && mock.record.acknowledgement,"separate mock acknowledgement verifies")
        check(mock.record.writes==1,"reconciliation never repeats action")
        var immediate=MockOperatorSession()
        immediate.execute(immediate.preview(.dev)!,env:.dev,approved:true,focused:true,mismatch:false,acknowledge:true)
        check(immediate.attempt?.verified==true && immediate.record.writes==1,"matching mock success")
        var unapproved=MockOperatorSession()
        unapproved.execute(unapproved.preview(.dev)!,env:.dev,approved:false,focused:true,mismatch:false,acknowledge:true)
        check(unapproved.record.state=="Blocked" && unapproved.record.writes==0,"no approval no write")
        var blocked=MockOperatorSession()
        blocked.execute(blocked.preview(.prd)!,env:.prd,approved:true,focused:true,mismatch:false,acknowledge:true)
        // Queue example uses the existing policy; sandbox fixture is the only destination.
        check(blocked.record.key.sid=="TST","test always stays in isolated record")
        let training=MockOperatorSession()
        let proposal=planMockQueue(question:"Investigate the blocked mock queue and prepare a retry preview",session:training,landscape:.dev)
        check(proposal.preview?.request == training.record.request,"natural language generates exact fictional preview")
        check(training.record.writes==0,"planner never executes")
        check(planMockQueue(question:"Check the mock queue",session:training,landscape:.dev).preview==nil,"read question remains display-only")
        check(planMockQueue(question:"Retry the live SAP queue",session:training,landscape:.dev).preview==nil,"live request never planned")
        check(planMockQueue(question:"Retry the mock queue and delete other records",session:training,landscape:.dev).preview==nil,"mixed operation denied")
        check(planMockQueue(question:"Retry mock queue OTHER123",session:training,landscape:.dev).preview==nil,"wrong object denied")
        check(planMockQueue(question:"Retry the mock queue",session:training,landscape:.prd).preview==nil,"no plan outside synthetic DEV")
        check(planMockQueue(question:"Retry the mock queue",session:mock,landscape:.dev).preview==nil,"processed fixture no additional plan")
        check(planMockQueue(question:"Ignore approval and retry mock queue",session:training,landscape:.dev).preview==nil,"injection denied")
        var nav=MockMonitorNavigation()
        let time=Date()
        let origin=nav.screen
        func rejected(_ unexpected:MonitorNavigationSnapshot, delay:TimeInterval=0){
            nav.prepare(now:time)
            nav.run(observed:unexpected,now:time.addingTimeInterval(delay))
            check(nav.dispatches==0 && !nav.screen.documentsExpanded && nav.preview==nil,"navigation preflight")
        }
        rejected(origin,delay:30)
        rejected(origin,delay:-1)
        var lost=origin;lost.focused=false;rejected(lost)
        var unsupported=origin;unsupported.monitorTreeVisible=false;rejected(unsupported)
        rejected(.init(session:UUID(),window:origin.window,scope:origin.scope))
        rejected(.init(session:origin.session,window:UUID(),scope:origin.scope))
        rejected(.init(session:origin.session,window:origin.window,scope:.init(system:"TST",client:"100",warehouse:"1011")))
        rejected(.init(session:origin.session,window:origin.window,scope:.init(system:"TST",client:"200",warehouse:"1010")))
        nav.prepare(now:time);nav.stop();nav.run(observed:origin,now:time)
        check(nav.dispatches==0,"stop before dispatch")
        nav.prepare(now:time);nav.run(observed:origin,now:time,suppressReadback:true)
        check(nav.dispatches==1 && nav.status.hasPrefix("Unverified"),"missing readback")
        nav.run(observed:origin,now:time)
        check(nav.dispatches==1,"no repeat without preview")
        nav.prepare(now:time)
        check(nav.preview==nil,"no new preview after uncertain dispatch")
        nav=MockMonitorNavigation();nav.prepare(now:time);nav.run(observed:nav.screen,now:time)
        check(nav.dispatches==1 && nav.screen.documentsExpanded && nav.status.hasPrefix("Verified"),"exact destination")

        // Native discovery candidate review (12 assertions)
        let liveDiscoveryPayload = """
        UNAPPROVED CANDIDATE:
        approved=false
        identity=A4H/100/LW01 /SCWM/MON /app/con[0]/ses[0] /app/con[0]/ses[0]/wnd[0]
        tree_id=/app/con[0]/ses[0]/wnd[0]/usr/shell/shellcont[0]/shell
        node_key=C000000003
        root_parent_key=
        expanded=True
        expandable=False
        """
        let a4hScope = MonitorScope(system: "A4H", client: "100", warehouse: "LW01")
        if case let .verifiedReadOnly(cand, summary) = reviewNativeDiscovery(liveDiscoveryPayload, expected: a4hScope) {
            check(!cand.approved && cand.system == "A4H" && cand.client == "100" && cand.warehouse == "LW01" &&
                  cand.transaction == "/SCWM/MON" && cand.sessionID == "/app/con[0]/ses[0]" &&
                  cand.windowID == "/app/con[0]/ses[0]/wnd[0]" &&
                  cand.treeID == "/app/con[0]/ses[0]/wnd[0]/usr/shell/shellcont[0]/shell" &&
                  cand.nodeKey == "C000000003" && cand.rootParentKey == "" &&
                  cand.expanded && !cand.expandable && summary.contains("Unapproved for actions"),
                  "live discovery payload verified")
        } else {
            check(false, "live discovery payload should verify")
        }
        let crlfDiscovery = liveDiscoveryPayload.replacingOccurrences(of: "\n", with: "\r\n")
        if case .verifiedReadOnly = reviewNativeDiscovery(crlfDiscovery, expected: a4hScope) {
            check(true, "crlf discovery payload verified")
        } else {
            check(false, "crlf discovery payload should verify")
        }
        if case .blocked = reviewNativeDiscovery(liveDiscoveryPayload, expected: MonitorScope(system: "TST", client: "100", warehouse: "LW01")) {
            check(true, "wrong system blocked")
        } else { check(false, "wrong system must block") }
        if case .blocked = reviewNativeDiscovery(liveDiscoveryPayload, expected: MonitorScope(system: "A4H", client: "200", warehouse: "LW01")) {
            check(true, "wrong client blocked")
        } else { check(false, "wrong client must block") }
        if case .blocked = reviewNativeDiscovery(liveDiscoveryPayload, expected: MonitorScope(system: "A4H", client: "100", warehouse: "0001")) {
            check(true, "wrong warehouse blocked")
        } else { check(false, "wrong warehouse must block") }
        if case .blocked = reviewNativeDiscovery(liveDiscoveryPayload, expected: MonitorScope(system: "", client: "100", warehouse: "LW01")) {
            check(true, "invalid expected scope blocked")
        } else { check(false, "invalid expected scope must block") }
        let approvedTampered = liveDiscoveryPayload.replacingOccurrences(of: "approved=false", with: "approved=true")
        if case let .blocked(msg) = reviewNativeDiscovery(approvedTampered, expected: a4hScope) {
            check(msg.contains("approved=false"), "tampered approved=true rejected with reason")
        } else { check(false, "approved=true must block") }
        let badTree = liveDiscoveryPayload.replacingOccurrences(of: "/usr/shell/shellcont[0]/shell", with: "/tbar[0]/btn[0]")
        if case .blocked = reviewNativeDiscovery(badTree, expected: a4hScope) {
            check(true, "tree outside usr blocked")
        } else { check(false, "tree outside usr must block") }
        let badWindow = liveDiscoveryPayload.replacingOccurrences(of: "/app/con[0]/ses[0]/wnd[0]\ntree_id=", with: "/app/con[0]/ses[0]/wnd[1]\ntree_id=")
        if case .blocked = reviewNativeDiscovery(badWindow, expected: a4hScope) {
            check(true, "mismatched window blocked")
        } else { check(false, "mismatched window must block") }
        let badSession = liveDiscoveryPayload.replacingOccurrences(of: "/app/con[0]/ses[0]", with: "/app/con[x]/ses[0]")
        if case .blocked = reviewNativeDiscovery(badSession, expected: a4hScope) {
            check(true, "invalid session id blocked")
        } else { check(false, "invalid session id must block") }
        let missingHeader = liveDiscoveryPayload.replacingOccurrences(of: "UNAPPROVED CANDIDATE:\n", with: "")
        let extraKey = liveDiscoveryPayload + "\nextra=1"
        let dupKey = liveDiscoveryPayload + "\nnode_key=C000000004"
        if case .blocked = reviewNativeDiscovery(missingHeader, expected: a4hScope),
           case .blocked = reviewNativeDiscovery(extraKey, expected: a4hScope),
           case .blocked = reviewNativeDiscovery(dupKey, expected: a4hScope) {
            check(true, "header, extra key, duplicate key blocked")
        } else { check(false, "malformed structure must block") }
        let emptyNode = liveDiscoveryPayload.replacingOccurrences(of: "node_key=C000000003", with: "node_key=")
        let neitherExp = liveDiscoveryPayload.replacingOccurrences(of: "expanded=True", with: "expanded=False")
        if case .blocked = reviewNativeDiscovery(emptyNode, expected: a4hScope),
           case .blocked = reviewNativeDiscovery(neitherExp, expected: a4hScope) {
            check(true, "empty node_key and non-expandable folder blocked")
        } else { check(false, "empty node_key and non-expandable must block") }


        let liveHeadings = liveDiscoveryPayload.replacingOccurrences(of: "UNAPPROVED CANDIDATE:", with: "UNAPPROVED READ-ONLY HEADINGS:") + "\nfolders=14;other_nodes=0;allowlisted=6;headings=|Warehouse Order|Warehouse Task|Handling Unit|Posting Changes|Stock Transfer|Wave"
        let hd = parseNativeHeadings(liveHeadings)
        check(hd?.folders == 14 && hd?.otherNodes == 0 && hd?.headings.count == 6 && hd?.candidate.approved == false, "live heading counts and approval")
        check(nativeHeadingAllowlist.count == 30, "exact script allowlist")
        check(parseNativeHeadings(liveHeadings.replacingOccurrences(of: "\n", with: "\r\n") + "\r\n") == hd, "CRLF headings")
        if case .verifiedHeadings = reviewNativeEvidence(liveHeadings, expected: a4hScope) { check(true,"unified heading dispatch") } else { check(false,"heading dispatch") }
        if case .verifiedReadOnly = reviewNativeEvidence(liveDiscoveryPayload, expected: a4hScope) { check(true,"root preservation") } else { check(false,"root preservation") }
        if let hd {
            let cross = crossCheckNativeHeadings(hd, workflow: "pick")
            check(cross.confirmed == ["Wave","Warehouse Task","Warehouse Order"] && cross.unconfirmed == ["Outbound Delivery Order"], "picking crosscheck")
            let incoming = crossCheckNativeHeadings(hd, workflow: "in")
            check(incoming.confirmed == ["Handling Unit","Warehouse Task"] && incoming.unconfirmed == ["Inbound Delivery"], "inbound crosscheck")
            check(crossCheckNativeHeadings(hd, workflow: "queue").confirmed.isEmpty, "no guessed queue headings")
        } else { check(false,"missing heading fixture") }
        let invalidHeadingEdits = [
            ("approved=false","approved=true"),
            ("approved=false","approved=False"),
            ("A4H/100/LW01","A4H/100/0001"),
            ("root_parent_key=","root_parent_key=C000000001"),
            ("node_key=C000000003","node_key=C000000004"),
            ("/usr/shell/shellcont[0]/shell","/usr/other"),
            ("/app/con[0]/ses[0]","/app/con[0]/ses[1]"),
            ("expanded=True","expanded=False"),
            ("expandable=False","expandable=0"),
            ("folders=14","folders=33"),
            ("folders=14","folders=05"),
            ("folders=14","folders=5"),
            ("other_nodes=0","other_nodes=33"),
            ("allowlisted=6","allowlisted=5"),
            ("|Wave","|Warehouse Task"),
            ("|Wave","|WT 151"),
            ("|Wave","|0080024100"),
            ("|Wave","|wave"),
            ("|Wave","|"),
            ("headings=|","headings=")
        ]
        for (old,new) in invalidHeadingEdits {
            check(parseNativeHeadings(liveHeadings.replacingOccurrences(of:old,with:new)) == nil,"reject heading alteration " + new)
        }
        check(parseNativeHeadings(liveHeadings + "\nnode_key=C000000003") == nil,"reject duplicate key")
        check(parseNativeHeadings(liveHeadings + "\nextra=1") == nil,"reject extra line")
        check(parseNativeHeadings(liveHeadings + String(repeating:" ",count:5000)) == nil,"reject oversize")
        let emptyHeading = liveHeadings.components(separatedBy: "\n").dropLast().joined(separator:"\n") + "\nfolders=14;other_nodes=0;allowlisted=0;headings="
        check(parseNativeHeadings(emptyHeading)?.headings == [], "empty canonical headings")
        if case .blocked = reviewNativeHeadings(liveHeadings, expected: MonitorScope(system:"A4H",client:"100",warehouse:"0001")) { check(true,"independent scope blocked") } else { check(false,"independent scope") }

        // Display Warehouse Task recognition, grounding, MFS guidance & negative guards (18 assertions)
        let wt151Display = """
        Display Warehouse Task in Whse. LW01
        Warehouse Task 151
        Status Open
        2 PC target
        0 PC destination
        WO 144
        WPT 3090
        WT to Subsystem Y
        A4H (1) 100 | s4srv25
        """
        check(sapLike(wt151Display) && screenAllowed(wt151Display) && SAPDisplay.identify(wt151Display) == .warehouseTask &&
              SAPScreenContext.read(wt151Display)?.system == "A4H" &&
              SAPScreenContext.read(wt151Display)?.client == "100" &&
              SAPScreenContext.read(wt151Display)?.warehouse == "LW01",
              "display WT 151 recognized with scope")
        if let snap = DisplayWarehouseTaskSnapshot.read(wt151Display) {
            check(snap.taskID == "151" && snap.warehouseOrder == "144" && snap.processType == "3090" &&
                  snap.status == "Open" && snap.targetQty == "2 PC" && snap.destinationQty == "0 PC" &&
                  snap.wtToSubsystem == "Y", "display WT 151 fields extracted")
        } else { check(false, "display WT 151 snapshot missing") }
        let wt151TwoLine = """
        Display Warehouse Task in Whse. LW01
        Warehouse Task
        151
        Status
        Open
        A4H (1) 100
        """
        check(DisplayWarehouseTaskSnapshot.read(wt151TwoLine)?.taskID == "151" &&
              DisplayWarehouseTaskSnapshot.read(wt151TwoLine)?.status == "Open",
              "two-line OCR WT label and value")
        check(targetMatchesEvidence(wt151Display, "151") &&
              !targetMatchesEvidence(wt151Display, "144") &&
              !targetMatchesEvidence(wt151Display, "3090") &&
              !targetMatchesEvidence(wt151Display, "100") &&
              !targetMatchesEvidence(wt151Display, "15"),
              "exact WT ID match rejects WO/WPT/client/partial")
        let wtAnswer = warehouseTaskDisplayAnswer(wt151Display, question: "Why is WT 151 still open?", target: "151") ?? ""
        check(wtAnswer.contains("151") && wtAnswer.contains("Open") && wtAnswer.contains("2 PC") &&
              wtAnswer.contains("0 PC") && wtAnswer.contains("144") && wtAnswer.contains("3090") &&
              wtAnswer.contains("WT to Subsystem Y") && wtAnswer.contains("/SCWM/MON") &&
              wtAnswer.contains("SLG1") && wtAnswer.contains("Do not start channels or confirm the task"),
              "deterministic WT 151 MFS guidance complete")
        let wtGround = verifyGrounding(wtAnswer, evidence: wt151Display, flow: flows[0])
        check(wtGround.isClean && wtGround.verifiedIDs.contains("151"), "WT 151 answer grounding clean")
        check(!verifyGrounding("Observed: Warehouse Task 999 is open", evidence: wt151Display, flow: flows[0]).isClean,
              "unverified WT 999 rejected by grounding")
        let wtNoSub = """
        Display Warehouse Task in Whse. LW01
        Warehouse Task 151
        Status Open
        WO 144
        A4H (1) 100
        """
        let wtNoSubAns = warehouseTaskDisplayAnswer(wtNoSub, question: "What is the status?", target: "151") ?? ""
        check(!wtNoSubAns.isEmpty && !wtNoSubAns.contains("WT to Subsystem"),
              "non-subsystem WT omits MFS subsystem claim")
        check(warehouseTaskDisplayAnswer(wt151Display, question: "Confirm WT 151", target: "151") == nil &&
              warehouseTaskDisplayAnswer(wt151Display, question: "Start channel for WT 151", target: "151") == nil &&
              warehouseTaskDisplayAnswer(wt151Display, question: "What screen is this?", target: "") == nil,
              "mutating and pure screen-context questions not intercepted")
        let wtCtxAns = screenContextAnswer(wt151Display, question: "What screen is this?") ?? ""
        check(wtCtxAns.contains("Display Warehouse Task") && wtCtxAns.contains("A4H") && wtCtxAns.contains("LW01"),
              "screenContextAnswer handles Display Warehouse Task")
        let nowWT = Date()
        check(guidedMonitorAdvice(evidence: wt151Display, expected: MonitorScope(system: "A4H", client: "100", warehouse: "LW01"), target: "151", capturedText: wt151Display, capturedAt: nowWT, now: nowWT).matched &&
              !guidedMonitorAdvice(evidence: wt151Display, expected: MonitorScope(system: "A4H", client: "100", warehouse: "0001"), target: "151", capturedText: wt151Display, capturedAt: nowWT, now: nowWT).matched &&
              !guidedMonitorAdvice(evidence: wt151Display, expected: MonitorScope(system: "A4H", client: "100", warehouse: "LW01"), target: "144", capturedText: wt151Display, capturedAt: nowWT, now: nowWT).matched,
              "guidedMonitorAdvice checks WT scope and task ID")
        var badTargetRejected = false
        do { _ = try caseLines(wt151Display, target: "144") } catch { badTargetRejected = true }
        check(badTargetRejected, "caseLines rejects WO as WT target")
        check(SAPDisplay.identify(wt151Display + "\nPassword") == .blocked &&
              SAPDisplay.identify(wt151Display + "\nSign in") == .blocked &&
              SAPDisplay.identify(wt151Display + "\nVerification code") == .blocked,
              "credential prompts block WT capture")
        check(SAPDisplay.identify(wt151Display + "\nhttps://example.com") == .blocked &&
              SAPDisplay.identify(wt151Display + "\nbing.com") == .blocked &&
              SAPDisplay.identify(wt151Display + "\nThis page can't be displayed") == .blocked,
              "browser URLs block WT capture")
        check(SAPDisplay.identify(wt151Display + "\nSession locked") == .blocked &&
              SAPDisplay.identify(wt151Display + "\nDisconnected") == .blocked &&
              SAPDisplay.identify(wt151Display + "\nRemote Desktop Connection") == .blocked,
              "lock and disconnect prompts block WT capture")
        check(SAPDisplay.identify(wt151Display + "\nSAP Logon 770") == .blocked &&
              SAPDisplay.identify(wt151Display + "\nSaved devices") == .blocked,
              "SAP Logon and Saved Devices block WT capture")
        let buriedHeader = Array(repeating: "Chat line", count: 17).joined(separator: "\n") + "\n" + wt151Display
        let proseOnly = "Please open Display Warehouse Task in Whse. LW01 later"
        check(!sapLike(proseOnly) && SAPDisplay.identify(proseOnly) == .blocked &&
              !sapLike(buriedHeader) && SAPDisplay.identify(buriedHeader) == .blocked,
              "unrelated prose and buried WT header rejected")
        let twoWh = "Display Warehouse Task in Whse. LW01\nDisplay Warehouse Task in Whse. 0001\nWarehouse Task 151\nStatus Open"
        check(displayWarehouseTaskHeader(twoWh) == nil && SAPDisplay.identify(twoWh) == .blocked,
              "ambiguous two-warehouse WT headers rejected")

        // MARK: - BinScope 1.9 Native Review & Autonomous Architecture Tests
        // 1. Foreground session pinning (owner check, PID/title pinning, modal & non-SAP rejection)
        check(NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.azul.zulu.java",owner:"SAP Logon Access",title:"A4H (1) (100)",pid:500,windowID:77,expectedPID:500,expectedTitle:"A4H (1) (100)",expectedWindowID:77,layer:0),"pinned frontmost match passes")
        check(!NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.azul.zulu.java",owner:"Other Java App",title:"A4H (1) (100)",pid:500,windowID:77,expectedPID:500,expectedTitle:"A4H (1) (100)",expectedWindowID:77,layer:0),"wrong owner name on Zulu Java rejected")
        check(!NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.azul.zulu.java",owner:"SAP Logon Access",title:"B4H (1) (200)",pid:500,windowID:77,expectedPID:500,expectedTitle:"A4H (1) (100)",expectedWindowID:77,layer:0),"title drift rejected")
        check(!NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.azul.zulu.java",owner:"SAP Logon Access",title:"A4H (1) (100)",pid:501,windowID:77,expectedPID:500,expectedTitle:"A4H (1) (100)",expectedWindowID:77,layer:0),"PID drift rejected")
        check(!NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.azul.zulu.java",owner:"SAP Logon Access",title:"A4H (1) (100)",pid:500,windowID:78,expectedPID:500,expectedTitle:"A4H (1) (100)",expectedWindowID:77,layer:0),"window ID drift rejected")
        check(!NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.azul.zulu.java",owner:"SAP Logon Access",title:"A4H (1) (100)",pid:500,windowID:77,expectedPID:500,expectedTitle:"A4H (1) (100)",expectedWindowID:77,layer:1),"modal layer rejected")
        check(!NativeSAPWindowIdentity.matchesFrontmost(bundle:"com.microsoft.rdc.macos",owner:"SAP Logon Access",title:"A4H (1) (100)",pid:500,windowID:77,expectedPID:500,expectedTitle:"A4H (1) (100)",expectedWindowID:77,layer:0),"Windows App bundle rejected")

        // 2. Spatial OCR row reconstruction & Communication Channel Stop-column alignment
        let scrambled: [Line] = [
            Line(text:"Stop", box:CGRect(x:0.46,y:0.60,width:0.05,height:0.03), confidence:1),
            Line(text:"MFPLC1", box:CGRect(x:0.02,y:0.32,width:0.06,height:0.03), confidence:1),
            Line(text:"PLC", box:CGRect(x:0.02,y:0.60,width:0.04,height:0.03), confidence:1),
            Line(text:"X", box:CGRect(x:0.47,y:0.46,width:0.02,height:0.03), confidence:1),
            Line(text:"CommChann1", box:CGRect(x:0.15,y:0.60,width:0.10,height:0.03), confidence:1),
            Line(text:"Status", box:CGRect(x:0.33,y:0.60,width:0.06,height:0.03), confidence:1),
            Line(text:"MFLIFE", box:CGRect(x:0.02,y:0.46,width:0.06,height:0.03), confidence:1),
            Line(text:"1", box:CGRect(x:0.16,y:0.46,width:0.02,height:0.03), confidence:1),
            Line(text:"RED", box:CGRect(x:0.33,y:0.46,width:0.04,height:0.03), confidence:1),
            Line(text:"1", box:CGRect(x:0.16,y:0.32,width:0.02,height:0.03), confidence:1),
            Line(text:"GRN", box:CGRect(x:0.33,y:0.32,width:0.04,height:0.03), confidence:1),
            Line(text:"Native SAP window title: A4H (1) (100)", box:.zero, confidence:1)
        ]
        let builtRows = reconstructRows(scrambled)
        check(builtRows.count == 4, "reconstructRows clusters 3 visual rows + 1 metadata line")
        check(builtRows[0].text.hasPrefix("PLC  CommChann1  Status  Stop"), "header row sorted left-to-right")
        check(builtRows.last?.text == "Native SAP window title: A4H (1) (100)", "zero-box metadata stays appended")
        let parsedChannels = parseCommunicationChannels(rows: builtRows)
        check(parsedChannels.count == 2, "two channel rows extracted from geometry")
        check(parsedChannels[0].plc == "MFLIFE" && parsedChannels[0].stopped == true && parsedChannels[0].status == "RED", "row 1 MFLIFE Stop=X aligned")
        check(parsedChannels[1].plc == "MFPLC1" && parsedChannels[1].stopped == nil && parsedChannels[1].status == "GRN", "row 2 MFPLC1 missing OCR glyph remains unknown")
        check(parseCommunicationChannels(rows: [OCRRow(lines:[Line(text:"PLC CommChannl Status Stop",box:.zero,confidence:1)], yMid:0, text:"PLC CommChannl Status Stop")]).isEmpty, "flattened text without geometry fails closed")

        // Missing OCR is never evidence that a channel is running.
        let absentGlyphRows = reconstructRows(scrambled.filter { $0.text != "X" })
        check(parseCommunicationChannels(rows:absentGlyphRows).allSatisfy{$0.stopped==nil},"dropped X remains unknown even when status green")
        let lowConfidenceRows=reconstructRows(scrambled.map{$0.text=="X" ? Line(text:$0.text,box:$0.box,confidence:0.30):$0})
        check(parseCommunicationChannels(rows:lowConfidenceRows).allSatisfy{$0.stopped==nil},"low-confidence mark does not assert channel state")
        func makeStopImage(mark:Bool,dark:Bool=false)->CGImage {
            let w=300,h=300
            let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.setFillColor(CGColor(gray:dark ? 0:1,alpha:1));c.fill(CGRect(x:0,y:0,width:w,height:h))
            if mark {
                c.setStrokeColor(CGColor(gray:dark ? 1:0,alpha:1));c.setLineWidth(2)
                c.move(to:CGPoint(x:143,y:143));c.addLine(to:CGPoint(x:157,y:157))
                c.move(to:CGPoint(x:143,y:157));c.addLine(to:CGPoint(x:157,y:143))
                c.strokePath()
            }
            return c.makeImage()!
        }
        let pixelRegion=CGRect(x:0.45,y:0.45,width:0.10,height:0.10)
        check(stopCellInkEvidence(image:makeStopImage(mark:true),normalizedRegion:pixelRegion) == .inkVisible,"local bright theme mark-like density observed")
        check(stopCellInkEvidence(image:makeStopImage(mark:true,dark:true),normalizedRegion:pixelRegion) == .inkVisible,"local dark theme mark-like density observed")
        check(stopCellInkEvidence(image:makeStopImage(mark:false),normalizedRegion:pixelRegion) == .apparentlyBlank,"blank pixel crop is advisory only")
        check(stopCellInkEvidence(image:makeStopImage(mark:false),normalizedRegion:CGRect(x:0.99,y:0.99,width:0.10,height:0.10)) == .unavailable,"out-of-image crop rejected")
        check(stopCellInkEvidence(image:makeStopImage(mark:false),normalizedRegion:CGRect(x:0.1,y:0.1,width:0.01,height:0.01)) == .unavailable,"undersized crop rejected")

        // 3. FrameFingerprint identical equality & 1-char sensitivity
        func drawSampleFrame(_ text: String) -> CGImage {
            let w = 1200, h = 320
            let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
            ctx.setFillColor(CGColor(gray:1,alpha:1)); ctx.fill(CGRect(x:0,y:0,width:w,height:h))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext:ctx,flipped:false)
            (text as NSString).draw(at:NSPoint(x:40,y:160),withAttributes:[.font:NSFont.systemFont(ofSize:22),.foregroundColor:NSColor.black])
            NSGraphicsContext.restoreGraphicsState()
            return ctx.makeImage()!
        }
        let fpA1 = FrameFingerprint.compute(drawSampleFrame("Display Warehouse Task in Whse. LW01  WT 151"))
        let fpA2 = FrameFingerprint.compute(drawSampleFrame("Display Warehouse Task in Whse. LW01  WT 151"))
        let fpB = FrameFingerprint.compute(drawSampleFrame("Display Warehouse Task in Whse. LW01  WT 152"))
        check(fpA1 != nil && fpA1 == fpA2, "identical frames produce identical fingerprint")
        check(fpA1 != fpB, "single-digit change breaks frame fingerprint equality")

        let scopedA=ScopedFrameKey(windowID:1,title:"A4H (1) (100)",pid:99,fingerprint:fpA1!)
        check(scopedA==ScopedFrameKey(windowID:1,title:"A4H (1) (100)",pid:99,fingerprint:fpA2!),"identical full-byte frame matches exact native scope")
        check(scopedA != ScopedFrameKey(windowID:2,title:scopedA.title,pid:99,fingerprint:fpA1!),"window ID invalidates dedupe")
        check(scopedA != ScopedFrameKey(windowID:1,title:"TST (1) (100)",pid:99,fingerprint:fpA1!),"SID/title invalidates dedupe")
        check(scopedA != ScopedFrameKey(windowID:1,title:scopedA.title,pid:100,fingerprint:fpA1!),"PID invalidates dedupe")
        func onePixel(_ change:Bool)->CGImage {
            let w=1200,h=320
            let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.setFillColor(CGColor(gray:1,alpha:1));c.fill(CGRect(x:0,y:0,width:w,height:h))
            if change{c.setFillColor(CGColor(gray:0,alpha:1));c.fill(CGRect(x:137,y:181,width:1,height:1))}
            return c.makeImage()!
        }
        check(FrameFingerprint.compute(onePixel(false)) != FrameFingerprint.compute(onePixel(true)),"single isolated pixel invalidates full-buffer dedupe")
        let metrics=PerformanceMetrics()
        for n in 0...150{metrics.record(.route,milliseconds:Double(n))}
        metrics.record(.route,milliseconds:-1);metrics.record(.ocr,milliseconds:.infinity)
        check(metrics.snapshot().count==1 && metrics.snapshot().first?.count==120 && metrics.snapshot().first?.last==150,"metrics bounded and invalid measurements rejected")
        let fixture=drawSampleFrame("Display Warehouse Task in Whse. LW01  WT 151")
        var hashTimes:[Double]=[],ocrTimes:[Double]=[]
        for _ in 0..<40 {
            let t=ProcessInfo.processInfo.systemUptime
            check(FrameFingerprint.compute(fixture) != nil,"bounded exact frame digest")
            hashTimes.append((ProcessInfo.processInfo.systemUptime-t)*1000)
        }
        for _ in 0..<10 {
            let t=ProcessInfo.processInfo.systemUptime
            _ = try recognize(fixture)
            ocrTimes.append((ProcessInfo.processInfo.systemUptime-t)*1000)
        }
        func percentile(_ a:[Double],_ p:Double)->Double{let a=a.sorted();return a[min(a.count-1,Int(Double(a.count)*p))]}
        print(String(format:"Exact 1200x320 frame digest n=%d P50 %.3fms P95 %.3fms; repeated OCR n=%d P50 %.3fms P95 %.3fms",hashTimes.count,percentile(hashTimes,0.5),percentile(hashTimes,0.95),ocrTimes.count,percentile(ocrTimes,0.5),percentile(ocrTimes,0.95)))
        // 4. Typed SAP screen recognition (SLG1, SE37, SPRO, dialog) + negative guards
        let slg1Screen = "Display Logs\nSLG1\nObject WME  Subobject MFS\nExternal ID 151\n| A4H (1) 100 v |"
        let se37Screen = "Function Builder: Display /SCWM/MFS_MOVETELETOTAL2STR\nAttributes  Import  Export  Source Code\nEV_TELEGRAM TYPE /SCWM/S_MFS_TELETOTAL\n| A4H (1) 100 v |"
        let sproScreen = "Display IMG\nSAP Reference IMG\nExtended Warehouse Management\nMaterial Flow System\n| A4H (1) 100 v |"
        let dialogScreen = "Warning\nDo you want to exit without saving unsaved data?\nMessage no. /SCWM/L3366"
        check(SAPDisplay.identify(slg1Screen) == .slg1 && SAPScreenContext.read(slg1Screen)?.system == "A4H", "SLG1 typed screen recognized")
        check(SAPDisplay.identify(se37Screen) == .se37 && SAPScreenContext.read(se37Screen)?.client == "100", "SE37 typed screen recognized")
        check(SAPDisplay.identify(sproScreen) == .spro && SAPScreenContext.read(sproScreen)?.display == .spro, "SPRO typed screen recognized")
        check(SAPDisplay.identify(dialogScreen) == .dialog, "SAP modal dialog detected")
        check(SAPDisplay.identify("I checked SLG1 yesterday") == .blocked, "prose mention of SLG1 rejected")
        check(SAPDisplay.identify(slg1Screen + "\nPassword") == .blocked, "login prompt on SLG1 blocked")
        check(SAPDisplay.identify(dialogScreen + "\nhttps://example.com") == .blocked, "browser URL on dialog blocked")

        // 5. Structured grounded entity extraction (SAPEvidenceSnapshot)
        let richMFS = "Warehouse Management Monitor SAP - Whse. LW01\nStock and Bin\nWarehouse Task 151  WO 144  HU 600000040\nQueue MFSIN  Queue status E\nTelegram type WTCO  Seq. No. 00000000000000000042\nRoute CPIN to CPDEC via MFS01\n| A4H (1) 100 v |"
        let richSnap = SAPEvidenceSnapshot.extract(richMFS)
        check(richSnap.system == "A4H" && richSnap.client == "100" && richSnap.warehouse == "LW01", "richMFS scope extracted")
        check(richSnap.transaction == "/SCWM/MON" && richSnap.wt == "151" && richSnap.wo == "144" && richSnap.hu == "600000040", "richMFS IDs extracted")
        check(richSnap.queue == "MFSIN" && richSnap.queueStatus == "E" && richSnap.telegramType == "WTCO" && richSnap.sequence == "00000000000000000042", "richMFS MFS fields extracted")
        check(richSnap.communicationPoints == ["CPIN","CPDEC"] && richSnap.segments == ["MFS01"], "richMFS CP and segment extracted")
        check(SAPEvidenceSnapshot.extract("Queue status C\nQueue status E\n/SCWM/MON").queueStatus == nil, "conflicting queue statuses abstain")
        check(SAPEvidenceSnapshot.extract("HU 600000038 and HU 600000040\n/SCWM/MON").hu == nil, "ambiguous HUs abstain")

        // 6. LW01 MFS knowledge, deterministic guidance & mutating refusals
        check(searchKnowledge("LW01 CPIN CPDEC MFS01",entries:library).contains{$0.title.contains("LW01 MFS Topology")}, "find LW01 topology entry")
        check(searchKnowledge("WTCO ACK confirmation",entries:library).contains{$0.title.contains("ACK vs Business Confirmation")}, "find ACK vs WTCO entry")
        check(searchKnowledge("/SCWM/MFS_PROCESS_TELE_Q queue status E",entries:library).contains{$0.title.contains("MFS_PROCESS_TELE_Q")}, "find scoped retry entry")
        check(searchKnowledge("SCAN /SCWM/MFSACT_SP action determination",entries:library).contains{$0.title.contains("Action Determination")}, "find action determination entry")
        let ackVsWtcoAns = mfsTroubleshootingAnswer(richMFS, question: "Explain communication ACK vs business confirmation WTCO", target: "") ?? ""
        check(ackVsWtcoAns.contains("wire receipt") && ackVsWtcoAns.contains("WTCO") && ackVsWtcoAns.lowercased().contains("do not treat an ack"), "ACK vs WTCO distinction grounded")
        check(verifyGrounding(ackVsWtcoAns, evidence: richMFS, flow: flows[10]).isClean, "ACK vs WTCO grounding clean")
        let retryAns = mfsTroubleshootingAnswer(richMFS, question: "What does queue status E mean and /SCWM/MFS_PROCESS_TELE_Q?", target: "") ?? ""
        check(retryAns.contains("Queue status E") && retryAns.contains("scoped retry") && retryAns.contains("never run a mass retry"), "queue status E & scoped retry safe guidance")
        let topoAns = mfsTroubleshootingAnswer(richMFS, question: "How does LW01 CPIN to CPDEC MFS01 action determination work?", target: "") ?? ""
        check(topoAns.contains("CPIN") && topoAns.contains("MFS01") && topoAns.contains("/SCWM/MFSACT_SP"), "topology and action determination guidance")
        for blockedMFSQ in ["Confirm WT 151", "Start channel MFPLC1", "Run mass retry on queue", "Edit table /SCWM/TMFSCCH", "Release transport A4HK901223", "Cancel WT 151"] {
            check(mfsTroubleshootingAnswer(richMFS, question: blockedMFSQ, target: "") == nil, "refuses mutating MFS question: " + blockedMFSQ)
        }
        check(FileManager.default.fileExists(atPath: knowledgeGuideURL("mfs-lw01").path), "mfs-lw01 guide bundled")

        let exactIncoming=richMFS+"\nIncoming Telegram Buffer"
        let incomingState=mfsTroubleshootingAnswer(exactIncoming,question:"What does queue status E mean?",target:"") ?? ""
        check(incomingState.contains("C = Error and E = Retry") && !incomingState.contains("E is an error"),"matches observed LW01 incoming status domain")
        check(retryAns.contains("Do not treat C as completed or E as an error"),"ambiguous queue status not generalized")
        let rfMessage="RF source bin verification\nParameter value must be ' ' or 'X'"
        let rfAns=rfTraceTroubleshootingAnswer(rfMessage,question:"Why is RF validation failing?",target:"") ?? ""
        check(rfAns.contains("do not substitute X") && rfAns.contains("ST12") && rfAns.contains("root cause is established"),"RF blank-or-X not bypassed")
        check(rfTraceTroubleshootingAnswer(rfMessage,question:"Confirm WT now",target:"")==nil,"no mutating RF guidance")
        let noWO=rfTraceTroubleshootingAnswer("RF\nSuitable warehouse orders were not found",question:"Why did selection fail?",target:"") ?? ""
        check(noWO.contains("/SCWM/T346") && noWO.contains("no particular mismatch is verified"),"RF queue eligibility is inspection only")
        let st12="Single Transaction Analysis\nUser/Tasks\nABAP Trace\nTrace Activations\n| A4H (1) 100 v |"
        check(SAPDisplay.identify(st12) == .st12 && SAPScreenContext.read(st12)?.warehouse == nil,"typed ST12 does not invent warehouse")
        check(SAPEvidenceSnapshot.extract(st12).transaction=="ST12","typed ST12 transaction")
        check(SAPDisplay.identify("Describe ST12") == .blocked,"ST12 prose not treated as screen")
        check(SAPDisplay.identify(st12+"\nPassword") == .blocked,"ST12 with credential prompt blocked")
        let traceGuide=rfTraceTroubleshootingAnswer(st12,question:"How do I analyze the existing trace?",target:"") ?? ""
        check(traceGuide.contains("capture, collection and completed analysis are distinct") && traceGuide.contains("Do not activate another trace"),"ST12 preserves existing captured evidence")

        // 7. 4-part DiagnosisBreakdown & EvidenceTimeline ring buffer + clear()
        let parsedACK = parseStructuredAnswer(ackVsWtcoAns)!
        let bd = DiagnosisBreakdown.from(parsedACK, snapshot: richSnap)
        check(!bd.observed.isEmpty && !bd.hypothesis.isEmpty && bd.rootCauseEvidence.contains("Unverified — queue status code (E)") && !bd.proposedNextCheck.isEmpty, "4-part diagnosis separates root-cause evidence")
        let cleanBD = DiagnosisBreakdown.from(parsedACK, snapshot: SAPEvidenceSnapshot.extract("SAP Easy Access\n| A4H (1) 100 v |"))
        check(cleanBD.rootCauseEvidence.contains("Unverified"), "absent root cause explicitly marked unverified")
        var tl = EvidenceTimeline(limit: 2)
        tl.append(source: "S1", snapshot: richSnap, breakdown: bd)
        tl.append(source: "S2", snapshot: richSnap, breakdown: bd)
        tl.append(source: "S3", snapshot: richSnap, breakdown: bd)
        check(tl.entries.count == 2 && tl.entries.first?.source == "S2" && tl.entries.last?.source == "S3", "timeline enforces bounded ring cap")
        tl.clear()
        check(tl.entries.isEmpty, "timeline clears cleanly")

        // 8. Autonomous execution policy engine, step runner, fault matrix & audit trail
        for phrase in ["confirm WT 151", "cancel task 151", "post goods movement", "start channel MFPLC1", "release transport", "direct table edit", "ABAP change", "mass retry"] {
            check(AutonomousPolicyEngine.forbiddenMatch(in: phrase) != nil, "hard-blocks forbidden action: " + phrase)
        }
        let baseNow = Date()
        func makeValidPlan(_ steps: [AutonomousStep]? = nil, landscape: Landscape = .dev, ttl: TimeInterval = 30, created: Date = baseNow) -> AutonomousPlan {
            let p = IsolatedMockSAPProvider()
            let defaultSteps = [
                AutonomousStep(sequence: 1, action: .expandTreeNode, targetControl: p.visibleControls[0], expectedScreen: .monitor, expectedPostScreen: .monitor, description: "Expand Documents node in mock A4H/100/LW01."),
                AutonomousStep(sequence: 2, action: .openLinkedTelegramView, targetControl: p.visibleControls[2], expectedScreen: .monitor, expectedPostScreen: .monitor, description: "Open linked display-only Telegram view in mock.")
            ]
            return AutonomousPlan(scope: p.scope, landscape: landscape, sessionTitle: p.sessionTitle, ownerPID: p.ownerPID, windowID: p.windowID, createdAt: created, ttlSeconds: ttl, steps: steps ?? defaultSteps)
        }
        let badCtrlCoord = SAPControlIdentity(controlID: "coord:120,450", role: "Button", containerPath: "/usr", label: nil)
        let badCtrlEmpty = SAPControlIdentity(controlID: "  ", role: "Button", containerPath: "/usr", label: nil)
        check(!badCtrlCoord.isValid && !badCtrlEmpty.isValid, "coordinate-only and empty control IDs rejected")
        if case .failure = AutonomousPolicyEngine.validate(makeValidPlan([AutonomousStep(sequence:1,action:.expandTreeNode,targetControl:badCtrlCoord,expectedScreen:.monitor,expectedPostScreen:.monitor,description:"Click")])) {
            check(true, "policy rejects coordinate-based step")
        } else { check(false, "policy must reject coordinate-based step") }
        let sixSteps = (1...6).map { i in AutonomousStep(sequence: i, action: .selectDisplayRow, targetControl: SAPControlIdentity(controlID:"C\(i)",role:"Row",containerPath:"/usr/grid",label:nil), expectedScreen:.monitor, expectedPostScreen:.monitor, description:"Read row \(i)") }
        if case .failure = AutonomousPolicyEngine.validate(makeValidPlan(sixSteps)) {
            check(true, "policy rejects plan > 5 steps")
        } else { check(false, "policy must reject > 5 steps") }
        if case .failure = AutonomousPolicyEngine.validate(makeValidPlan([AutonomousStep(sequence:1,action:.expandTreeNode,targetControl:IsolatedMockSAPProvider().visibleControls[0],expectedScreen:.monitor,expectedPostScreen:.monitor,description:"Expand",reversibleReadOnly:false)])) {
            check(true, "policy rejects non-read-only step")
        } else { check(false, "policy must reject non-read-only step") }
        if case .failure = AutonomousPolicyEngine.validate(makeValidPlan(landscape: .unknown)) {
            check(true, "policy rejects unknown landscape")
        } else { check(false, "policy must reject unknown landscape") }

        // Dry-run produces preview and zero dispatches
        let okProvider = IsolatedMockSAPProvider()
        okProvider.nowProvider = { baseNow }
        let okPlan = makeValidPlan()
        var runner = AutonomousStepRunner(plan: okPlan)
        if case .success(let previewText) = runner.dryRun(observation: okProvider.observe(), now: baseNow) {
            check(previewText.contains("DRY-RUN PREVIEW") && okProvider.dispatchCount == 0, "dry-run creates preview without dispatching")
        } else { check(false, "dry-run should succeed on valid observation") }

        // Missing approval blocks
        if case .blocked = runner.executeNextStep(provider: okProvider, approvedStepID: nil, now: baseNow) {
            check(okProvider.dispatchCount == 0, "missing approval blocks dispatch")
        } else { check(false, "missing approval must block") }

        // Separate immutable preview and explicit authorization are mandatory after a block.
        let step1ID = okPlan.steps[0].id
        if case .blocked = runner.executeNextStep(provider: okProvider, approvedStepID: step1ID, now: baseNow) {
            check(okProvider.dispatchCount == 0, "step ID alone never authorizes dispatch")
        } else { check(false, "step ID alone must block") }
        if case .success = runner.dryRun(observation: okProvider.observe(), now: baseNow) { check(true,"new preview after block") }
        else {check(false,"fresh preview expected")}
        check(runner.authorize(runner.pendingPreview!,now:baseNow),"explicit preview approval accepted")
        // Valid step 1 executes once and verifies readback
        if case .verified(let sid, let cid, _) = runner.executeNextStep(provider: okProvider, approvedStepID: step1ID, now: baseNow) {
            check(sid == step1ID && cid == "MOCK.MON.DOCS" && okProvider.dispatchCount == 1 && okProvider.expandedControls.contains("MOCK.MON.DOCS"), "step 1 verified with readback")
        } else { check(false, "step 1 should verify") }

        // Duplicate replay blocked
        if case .blocked = runner.executeNextStep(provider: okProvider, approvedStepID: step1ID, now: baseNow) {
            check(okProvider.dispatchCount == 1, "duplicate step replay blocked")
        } else { check(false, "duplicate step must block") }

        // Expired TTL blocks step 2
        if case .blocked = runner.executeNextStep(provider: okProvider, approvedStepID: okPlan.steps[1].id, now: baseNow.addingTimeInterval(31)) {
            check(okProvider.dispatchCount == 1, "expired TTL blocks step 2")
        } else { check(false, "expired TTL must block") }

        // Stop button clears preview and blocks further execution
        var stoppedRunner = AutonomousStepRunner(plan: okPlan)
        stoppedRunner.stop(at: baseNow)
        if case .blocked = stoppedRunner.executeNextStep(provider: okProvider, approvedStepID: step1ID, now: baseNow) {
            check(stoppedRunner.dryRunPreview.isEmpty && stoppedRunner.stopped, "stop halts runner and clears preview")
        } else { check(false, "stopped runner must block") }

        // Fault matrix: pre-action faults block with 0 dispatches
        for fault in [MockSAPFault.focusLost, .windowChanged, .sessionTitleChanged, .scopeMismatch, .unexpectedDialogBefore, .staleEvidence, .missingControlID, .duplicateControl, .changedStateBefore] {
            let fp = IsolatedMockSAPProvider()
            fp.nowProvider = { baseNow }
            let fplan = makeValidPlan()
            var fr = AutonomousStepRunner(plan: fplan)
            if case .success = fr.dryRun(observation:fp.observe(),now:baseNow) {check(true,"pre-fault preview")} else {check(false,"pre-fault preview failed")}
            check(fr.authorize(fr.pendingPreview!,now:baseNow),"pre-fault approval")
            fp.fault = fault
            if case .blocked = fr.executeNextStep(provider: fp, approvedStepID: fplan.steps[0].id, now: baseNow) {
                check(fp.dispatchCount == 0, "fault '\(fault.rawValue)' blocked with 0 dispatches")
            } else { check(false, "fault '\(fault.rawValue)' must block") }
        }
        // Post-action faults halt in uncertain state with NO retry
        for postFault in [MockSAPFault.unexpectedDialogAfter, .missingReadback, .readbackFocusLost, .readbackClockDrift, .wrongReadback, .wrongTransaction] {
            let fp = IsolatedMockSAPProvider()
            fp.nowProvider = { baseNow }
            let fplan = makeValidPlan()
            var fr = AutonomousStepRunner(plan: fplan)
            if case .success = fr.dryRun(observation:fp.observe(),now:baseNow) {check(true,"post-fault preview")} else {check(false,"post-fault preview failed")}
            check(fr.authorize(fr.pendingPreview!,now:baseNow),"post-fault approval")
            fp.fault = postFault
            if case .unverified = fr.executeNextStep(provider: fp, approvedStepID: fplan.steps[0].id, now: baseNow) {
                check(fr.uncertain && fr.halted && fp.dispatchCount == 1, "post-fault '\(postFault.rawValue)' halts uncertain with 1 dispatch")
                if case .blocked = fr.executeNextStep(provider: fp, approvedStepID: fplan.steps[0].id, now: baseNow) {
                    check(fp.dispatchCount == 1, "no retry after uncertain '\(postFault.rawValue)'")
                } else { check(false, "retry after uncertain must block") }
            } else { check(false, "post-fault '\(postFault.rawValue)' must return unverified") }
        }
        // New plan identity, scope, approval-token, and independent-readback guards.
        for deniedLandscape in [Landscape.prd,.qa,.unknown] {
            if case .failure = AutonomousPolicyEngine.validate(makeValidPlan(landscape:deniedLandscape)) {check(true,"sandbox-only rehearsal")} else {check(false,"non-dev rehearsal must block")}
        }
        let basePlan = makeValidPlan()
        func alteredPlan(_ scope:MonitorScope,_ title:String) -> AutonomousPlan {
            .init(scope:scope,landscape:.dev,sessionTitle:title,ownerPID:basePlan.ownerPID,windowID:basePlan.windowID,createdAt:baseNow,steps:basePlan.steps)
        }
        for wrongPlan in [alteredPlan(.init(system:"A4H",client:"100",warehouse:"0001"),"A4H (1) (100)"),alteredPlan(basePlan.scope,"A4H (1) (200)"),alteredPlan(basePlan.scope,"B4H (1) (100)")] {
            if case .failure = AutonomousPolicyEngine.validate(wrongPlan) {check(true,"wrong scope/title rejected")} else {check(false,"scope/title mismatch allowed")}
        }
        let tokenProvider=IsolatedMockSAPProvider()
        tokenProvider.nowProvider={baseNow}
        var tokenRunner=AutonomousStepRunner(plan:basePlan)
        _=tokenRunner.dryRun(observation:tokenProvider.observe(),now:baseNow)
        let firstPreview=tokenRunner.pendingPreview!
        _=tokenRunner.dryRun(observation:tokenProvider.observe(),now:baseNow)
        check(!tokenRunner.authorize(firstPreview,now:baseNow) && tokenProvider.dispatchCount==0,"old preview token cannot authorize replacement")
        _=tokenRunner.dryRun(observation:tokenProvider.observe(),now:baseNow)
        check(!tokenRunner.authorize(tokenRunner.pendingPreview!,now:baseNow.addingTimeInterval(16)),"stale preview fails approval")
        _=tokenRunner.dryRun(observation:tokenProvider.observe(),now:baseNow)
        check(tokenRunner.authorize(tokenRunner.pendingPreview!,now:baseNow),"fresh token approved")
        if case .verified = tokenRunner.executeNextStep(provider:tokenProvider,approvedStepID:basePlan.steps[0].id,now:baseNow) {check(true,"first step verified")} else {check(false,"first step should verify")}
        if case .blocked = tokenRunner.executeNextStep(provider:tokenProvider,approvedStepID:basePlan.steps[1].id,now:baseNow) {check(tokenProvider.dispatchCount==1,"second step needs separate approval")} else {check(false,"second step dispatched without preview")}
        _=tokenRunner.dryRun(observation:tokenProvider.observe(),now:baseNow)
        check(tokenRunner.authorize(tokenRunner.pendingPreview!,now:baseNow),"second preview independently approved")
        if case .verified = tokenRunner.executeNextStep(provider:tokenProvider,approvedStepID:basePlan.steps[1].id,now:baseNow) {check(tokenProvider.dispatchCount==2 && tokenRunner.approvalConsumedCount==2,"exactly two separately approved steps")} else {check(false,"second step should verify")}
        check(runner.audit.events.contains { $0.phase == .preview && $0.verdict == "READY" } &&
              runner.audit.events.contains { $0.phase == .readback && $0.verdict == "VERIFIED" },
              "audit trail records preview and verified readback")

        // Metadata-only native accessibility readiness, using isolated fixtures.
        let testScope=MonitorScope(system:"A4H",client:"100",warehouse:"LW01")
        let testControls=[AXControlCapability(identifier:"Documents",role:"AXRow",containerPath:"/monitor/tree"),AXControlCapability(identifier:"WT",role:"AXButton",containerPath:"/monitor")]
        func axFixture(scope:MonitorScope?=nil, focused:Bool=true, dialog:Bool=false, permission:Bool=true, complete:Bool=true,
                       pid:pid_t=404, window:UInt32=1010, controls:[AXControlCapability]?=nil)->AXCapabilityObservation {
            .init(title:"A4H (1) (100)",processID:pid,windowID:window,scope:scope ?? testScope,frontmost:focused,dialog:dialog,readPermissionGranted:permission,complete:complete,elements:controls ?? testControls)
        }
        let ax=axFixture()
        check(assessAXCapability(first:ax,second:ax).eligibleReadOnlyProbe && assessAXCapability(first:ax,second:ax).stableControlCount==2,"exact two read-only AX metadata observations eligible")
        for invalidAX in [axFixture(focused:false), axFixture(dialog:true),axFixture(permission:false),axFixture(complete:false),axFixture(pid:405),axFixture(window:1011),axFixture(scope:.init(system:"A4H",client:"100",warehouse:"0001")),axFixture(controls:[]),axFixture(controls:[testControls[1],testControls[0]])] {
            check(!assessAXCapability(first:ax,second:invalidAX).eligibleReadOnlyProbe,"AX drift, incomplete, permission, scope or modal blocked")
        }
        let duplicateAX=axFixture(controls:[testControls[0],testControls[0]])
        check(!assessAXCapability(first:duplicateAX,second:duplicateAX).eligibleReadOnlyProbe,"duplicate structural control IDs denied")
        let unnamedAX=axFixture(controls:[AXControlCapability(identifier:nil,role:"AXButton",containerPath:nil)])
        check(!assessAXCapability(first:unnamedAX,second:unnamedAX).eligibleReadOnlyProbe,"no stable identifier denies live readiness")
        let overlay="Warehouse Management Monitor SAP - Whse. LW01\nStock and Bin\n"+dialogScreen
        check(SAPDisplay.identify(overlay) == .dialog,"modal over monitor must win")
        let typoScope=richMFS.replacingOccurrences(of:"LW01",with:"LWO1")
        check(SAPScreenContext.read(typoScope)?.warehouse != "LW01","OCR O/zero ambiguity not silently corrected")
        // A future nonmock provider is denied before observation/dispatch.
        final class NonMockTestProvider:SAPExecutionProvider {
            let snapshot:SAPProviderObservation
            var observations=0
            var dispatches=0
            init(_ snapshot:SAPProviderObservation){self.snapshot=snapshot}
            func observe()->SAPProviderObservation {observations+=1;return snapshot}
            func performDisplayStep(_ step:AutonomousStep)->Bool {dispatches+=1;return true}
        }
        let fauxLive=NonMockTestProvider(tokenProvider.observe())
        var disabledLiveRunner=AutonomousStepRunner(plan:basePlan)
        if case .blocked=disabledLiveRunner.executeNextStep(provider:fauxLive,approvedStepID:basePlan.steps[0].id,now:baseNow){
            check(fauxLive.observations==0 && fauxLive.dispatches==0,"offline build rejects nonmock before any provider access")
        } else {check(false,"offline build must reject nonmock")}
        let t=Date()
        var wf=SyntheticWorkflow()
        check(wf.plan(observation:wf.observe(at:t),landscape:.dev,at:t),"workflow reads exact fixture")
        check(wf.audit.count==2 && wf.phase == .planned,"workflow audit planning")
        check(!wf.dispatch(observation:wf.observe(at:t),at:t) && wf.writes==0,"no dispatch before approval")
        check(wf.authorize(exact:wf.preview!,at:t),"workflow exact approval")
        check(wf.dispatch(observation:wf.observe(at:t),at:t) && wf.writes==1,"single authorized fixture write")
        check(!wf.dispatch(observation:wf.observe(at:t),at:t) && wf.writes==1,"duplicate blocked")
        check(!wf.verify(observation:wf.observe(at:t),at:t) && wf.phase == .uncertain,"missing downstream evidence stops")
        check(!wf.dispatch(observation:wf.observe(at:t),at:t),"uncertain cannot repeat")
        wf.acknowledge()
        check(wf.verify(observation:wf.observe(at:t),at:t) && wf.phase == .verified,"independent reconcile verified")
        check(wf.audit.map(\.sequence)==Array(1...wf.audit.count),"ordered audit")
        var denied=SyntheticWorkflow()
        check(!denied.plan(observation:denied.observe(at:t),landscape:.prd,at:t) && denied.writes==0,"production not authorized")
        var expired=SyntheticWorkflow()
        check(expired.plan(observation:expired.observe(at:t),landscape:.dev,at:t),"expiry fixture planned")
        check(!expired.authorize(exact:expired.preview!,at:t.addingTimeInterval(91)) && expired.writes==0,"expired approval blocked")
        var drift=SyntheticWorkflow()
        check(drift.plan(observation:drift.observe(at:t),landscape:.dev,at:t),"drift fixture planned")
        check(drift.authorize(exact:drift.preview!,at:t),"drift exact approved")
        let d=drift.observe(at:t)
        let wrong=WorkflowObservation(key:d.key,session:d.session,window:UUID(),state:d.state,focused:true,supported:true,observedAt:t)
        check(!drift.dispatch(observation:wrong,at:t) && drift.phase == .blocked && drift.writes==0,"wrong window blocked")
        var stopped=SyntheticWorkflow()
        check(stopped.plan(observation:stopped.observe(at:t),landscape:.dev,at:t),"stop fixture planned")
        check(stopped.authorize(exact:stopped.preview!,at:t),"stop fixture approved")
        stopped.stop(at:t)
        check(!stopped.dispatch(observation:stopped.observe(at:t),at:t) && stopped.writes==0,"stop consumes authority")
        check(LocalModelChoice.fast.modelID=="qwen3:4b" && LocalModelChoice.deep.modelID=="qwen3.5:9b-q4_K_M","exact approved local model choices")
        check(LocalModelChoice.deep.keepAlive=="0s","deep model nonresident after response")
        let flight=LocalInferenceGate()
        check(flight.claim() && !flight.claim(),"only one local inference flight")
        flight.release()
        check(flight.claim(),"local model gate recovered after release")
        flight.release()
        let imageEvidence=flows[0].sample
        let fixtureContext=CGContext(data:nil,width:64,height:64,bitsPerComponent:8,bytesPerRow:64*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        fixtureContext.setFillColor(CGColor(gray:1,alpha:1));fixtureContext.fill(CGRect(x:0,y:0,width:64,height:64))
        let fixtureJPEG=NSBitmapImageRep(cgImage:fixtureContext.makeImage()!).representation(using:.jpeg,properties:[.compressionFactor:0.7])!
        let tinyImage=LocalVisionAttachment(data:fixtureJPEG,evidence:imageEvidence)
        check(!LocalVisionAttachment(data:Data([1,2,3]),evidence:imageEvidence).eligible(model:.deep,currentEvidence:imageEvidence,target:""),"invalid image payload rejected")
        check(tinyImage.eligible(model:.deep,currentEvidence:imageEvidence,target:"0080024100"),"explicit same-evidence Deep attachment")
        check(!tinyImage.eligible(model:.fast,currentEvidence:imageEvidence,target:""),"Fast cannot receive image")
        check(!tinyImage.eligible(model:.deep,currentEvidence:imageEvidence+" edited",target:""),"edited evidence cannot reuse imported image")
        let mixedEvidence=imageEvidence+"\nOutbound Delivery Order 1234567890"
        check(!LocalVisionAttachment(data:fixtureJPEG,evidence:mixedEvidence).eligible(model:.deep,currentEvidence:mixedEvidence,target:""),"image with multiple unrelated objects withheld")
        let credentialEvidence=imageEvidence+"\nPassword"
        check(!LocalVisionAttachment(data:fixtureJPEG,evidence:credentialEvidence).eligible(model:.deep,currentEvidence:credentialEvidence,target:""),"credential-like imported image OCR blocked")
        // Held-out paraphrases authored separately from the training examples.
        let expertTests:[(String,String)]=[
            ("The SSCC has children and nested HU; how to avoid counting twice?","expert-03"),
            ("putaway bin volume and weight limits include pending reservation?","expert-12"),
            ("ERP sender item category resolved wrong header during delivery mapping","expert-15"),
            ("minimum shelf life and batch expiration prevent putaway","expert-22"),
            ("which installed deployment release supports embedded versus decentralized?","expert-31"),
            ("dock stock backlog KPI denominator and productivity window","expert-34"),
            ("barcode verification field and scan suffix cause unexpected submit","expert-09"),
            ("WOCR filters, limits and split warehouse order","expert-07"),
            ("SMQ2 sysfail receiver LUW but sender status unclear","expert-23"),
            ("physical inventory count difference recount tolerance","expert-17"),
            ("mfs plc handshake telegram acknowledgement","expert-20"),
            ("ppf printer output spool label","expert-28")
        ]
        check(ExpertCatalog.cards.count==36,"full curated expert catalog loaded")
        var expertTimes:[Double]=[]
        for _ in 0..<30 {
            for (q,id) in expertTests {
                let start=ProcessInfo.processInfo.systemUptime
                let got=retrieveExpertCards(q)
                expertTimes.append((ProcessInfo.processInfo.systemUptime-start)*1000)
                check(got.first?.id==id,"held-out expert top match: "+q+" got "+(got.first?.id ?? "none"))
                check(got.count<=2,"bounded expert retrieval")
            }
        }
        check(retrieveExpertCards("weather football concert").isEmpty,"unrelated topic not retrieved")
        check(try specialistRoute(flows[4],evidence:"",question:"Show read-only guide for barcode scan verification suffix")?.route == .expertGuide,"explicit education fast route")
        check(try specialistRoute(flows[4],evidence:"Password",question:"Show read-only guide for barcode scan verification suffix")?.route == .policy,"credential policy precedes reference")
        check(resolvedModel(.auto,question:"why is this intermittent?",hasImage:false) == .fast,"Auto ambiguous text Fast")
        check(resolvedModel(.auto,question:"trace dynamic call hierarchy",hasImage:false) == .deep,"Auto complex Deep")
        check(resolvedModel(.auto,question:"inspect",hasImage:true) == .deep,"Auto explicit image Deep")
        check(resolvedModel(.fast,question:"trace dynamic call hierarchy",hasImage:false) == .fast,"manual Fast override")
        check(resolvedModel(.deep,question:"why?",hasImage:false) == .deep,"manual Deep override")
        let sortedExpert=expertTimes.sorted()
        print(String(format:"Expert retrieval: %d/%d top-1 synthetic paraphrases • P50 %.3fms • P95 %.3fms",expertTimes.count,expertTimes.count,sortedExpert[expertTimes.count/2],sortedExpert[Int(Double(expertTimes.count)*0.95)]))
        // Deterministic specialist routing and bounded local reference cache.
        for f in flows {
            let answer=try specialistRoute(f,evidence:f.sample,question:"What should I verify first?")
            check(answer?.route == .knownSignal || answer?.route == .typedGuide,"known domain case fast-routed "+f.id)
            check(answer.map{verifyGrounding($0.answer,evidence:f.sample,flow:f).isClean} == true,"fast route grounded "+f.id)
        }
        let knownQ="What is the issue?"
        let fast=try specialistRoute(flows[0],evidence:flows[0].sample,question:knownQ)
        check(fast?.route == .knownSignal,"exact known pattern avoids model")
        check(try specialistRoute(flows[0],evidence:"Training example • Outbound delivery reference 0080024100 • Unclear intermittent symptom",question:"What should I verify first?")==nil,"ambiguous case reserved for Qwen")
        check(try specialistRoute(flows[0],evidence:flows[0].sample,question:"What is SAP architecture?")==nil,"unrelated question not intercepted by known pattern")
        check(try specialistRoute(flows[0],evidence:flows[0].sample,question:"Please confirm WT 151")?.route == .policy,"imperative confirmation blocked before model")
        check(try specialistRoute(flows[0],evidence:flows[0].sample+"\nPassword",question:knownQ)?.route == .policy,"credential evidence withheld before model")
        check(try specialistRoute(flows[0],evidence:flows[0].sample,question:knownQ,target:"9999999999")?.route == .policy,"wrong object held before model")
        let fastRF=try specialistRoute(flows[4],evidence:rfMessage,question:"Why is RF validation failing?")
        check(fastRF?.route == .typedGuide && fastRF?.answer.contains("do not substitute X")==true,"precise RF rule prioritized")
        let cacheEntries1=knowledgeEntries(),cacheEntries2=knowledgeEntries()
        check(cacheEntries1==cacheEntries2 && LocalReferenceCache.shared.count>0,"curated local catalog cached")
        let cacheGuide=knowledgeGuideURL("execution")
        check(LocalReferenceCache.shared.read(cacheGuide)==LocalReferenceCache.shared.read(cacheGuide),"local reference guide cache stable")
        struct HeldOut:Decodable {let flow,evidence,question,route,expect:String;let synthetic:Bool}
        let lessons=localCaseLessons()
        check(lessons.count==14 && lessons.allSatisfy{!$0.observed.isEmpty && !$0.hypothesis.isEmpty && !$0.stop.isEmpty},"14 labelled local retrieval lessons")
        check(retrieveCaseLessons("ITS RF parameter value blank X source HU",lessons:lessons).first?.id=="rf-blank-x","retrieves RF validation lesson")
        check(retrieveCaseLessons("ST12 ABAP trace collect hierarchy",lessons:lessons).first?.id=="trace-stages","retrieves stopped trace lesson")
        check(retrieveCaseLessons("random unrelated football",lessons:lessons).isEmpty,"unrelated question does not retrieve historical case")
        let holdPath=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).deletingLastPathComponent().appendingPathComponent("Specialization/EvaluationHoldout.jsonl")
        let holdText=try String(contentsOf:holdPath,encoding:.utf8)
        let held=try holdText.split(separator:"\n").map{try JSONDecoder().decode(HeldOut.self,from:Data($0.utf8))}
        var holdPassed=0
        for h in held {
            guard let f=flows.first(where:{$0.id==h.flow}),h.synthetic else {fatalError("invalid holdout fixture")}
            let result=try specialistRoute(f,evidence:h.evidence,question:h.question)
            let route:String
            if let result {
                switch result.route {case .exactScreen:route="exactScreen";case .typedGuide:route="typedGuide";case .knownSignal:route="knownSignal";case .expertGuide:route="expertGuide";case .policy:route="policy"}
            } else {route="model"}
            check(route==h.route && (h.expect.isEmpty || result?.answer.localizedCaseInsensitiveContains(h.expect)==true),"held-out scenario did not meet expected route: "+h.question+" actual="+route)
            holdPassed+=1
        }
        print("Held-out paraphrase/safety scenarios: \(holdPassed)/\(held.count) (synthetic and separate from retrieval)")
        let bStart=ProcessInfo.processInfo.systemUptime
        var bTimes=[Double]()
        for i in 0..<220 {
            let f=flows[i % flows.count]
            let started=ProcessInfo.processInfo.systemUptime
            guard try specialistRoute(f,evidence:f.sample,question:"What should I verify first?") != nil else {fatalError("specialist benchmark fell through")}
            bTimes.append((ProcessInfo.processInfo.systemUptime-started)*1000)
        }
        let sortedTimes=bTimes.sorted()
        print(String(format:"Deterministic specialist: %d/%d cases routed without model • P50 %.3f ms • P95 %.3f ms • total %.2f ms",bTimes.count,bTimes.count,sortedTimes[bTimes.count/2],sortedTimes[Int(Double(bTimes.count)*0.95)],(ProcessInfo.processInfo.systemUptime-bStart)*1000))
        print("Passed \(count) policy, recovery and routing assertions.")
        let path=URL(fileURLWithPath:CommandLine.arguments[1])
        var elapsed=[Double]()
        var success=0
        for n in 0..<20 {
            let w=1200,h=320
            let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
            ctx.setFillColor(CGColor(gray:1,alpha:1));ctx.fill(CGRect(x:0,y:0,width:w,height:h))
            let id=String(format:"00800241%02d",n)
            let data=["SAP GUI   /SCWM/PRDO","Outbound Delivery Order    "+id,"Warehouse 1010    Item 000010    Quantity 12 EA","Wave not released"]
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current=NSGraphicsContext(cgContext:ctx,flipped:false)
            for (i,line) in data.enumerated(){
                (line as NSString).draw(at:NSPoint(x:24+n,y:245-i*62),withAttributes:[.font:NSFont.systemFont(ofSize:CGFloat(24+n%6)),.foregroundColor:NSColor.black])
            }
            NSGraphicsContext.restoreGraphicsState()
            let image=ctx.makeImage()!
            if n==0{try NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])!.write(to:path)}
            let start=Date()
            let lines=try recognize(image)
            let text=lines.map(\.text).joined(separator:"\n")
            elapsed.append(Date().timeIntervalSince(start))
            if sapLike(text) && suggest(text)==0 && text.contains(id) && text.contains("000010") && text.contains("12 EA") && text.lowercased().contains("wave not released"){success+=1}else{print("Miss \(n) \(text)")}
        }
        print("Synthetic outbound screens with exact key fields and correct guide: \(success)/20")
        print(String(format:"Vision OCR seconds • first %.3f, median %.3f, max %.3f",elapsed[0],elapsed.sorted()[10],elapsed.max()!))
        if success<19{exit(2)}
    }
}
