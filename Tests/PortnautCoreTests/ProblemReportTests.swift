import Foundation
import Testing
@testable import PortnautCore

/// 0.14: problem reports. Log lines are from real reports (November and December 2026), shortened.
@Suite
struct ProblemReportTests {
    // MARK: - Reading a session

    @Test func testCrashIsAProblem() {
        let slice = """

        [2026-11-21T22:00:42Z] wine C:\\Program Files (x86)\\Cat Daddy Games\\Mall Tycoon 3\\Mall3.exe
        msync: up and running.
        \tVK_KHR_swapchain v70
        011c:err:dmloader:get_system_default_gm_path Unable to find system path, default collection will not be available
        wine: Unhandled page fault on read access to 00000000 at address 0045424B (thread 011c), starting debugger...

        [2026-11-21T22:00:49Z] exited with code 5 after 7 seconds

        [2026-11-21T22:00:49Z] wineserver -w
        """
        let outcome = ProblemReport.outcome(of: slice)
        #expect(outcome?.program == "Mall3.exe")
        #expect(outcome?.crashLine == "page fault on read access to 00000000 at address 0045424B (thread 011c)")
        #expect(outcome?.exitCode == 5)
        #expect(outcome?.seconds == 7)
        #expect(outcome?.isProblem == true)
        #expect(outcome?.headline(name: "Mall Tycoon 3") == "Mall Tycoon 3 crashed")
        #expect(outcome?.explanation(name: "Mall Tycoon 3") == "Mall Tycoon 3 stopped working 7 seconds after it started.")
    }

    @Test func testQuickErrorExitIsAProblem() {
        let slice = """
        [2026-12-04T19:42:25Z] wine C:\\Program Files\\Siemens\\Solid Edge 2025\\Program\\Edge.exe
        0024:err:kerberos:kerberos_LsaApInitializePackage no Kerberos support, expect problems

        [2026-12-04T19:42:32Z] exited with code 5 after 7 seconds
        """
        let outcome = ProblemReport.outcome(of: slice)
        #expect(outcome?.program == "Edge.exe")
        #expect(outcome?.crashed == false)
        #expect(outcome?.isProblem == true)
        #expect(outcome?.explanation(name: "Solid Edge 2025") == "Solid Edge 2025 closed 7 seconds after it started, with error code 5.")
    }

    @Test func testNormalEndsAreNotProblems() {
        // Played for an hour, then quit with an error code: the person closed it.
        #expect(ProblemReport.outcome(of: "[2026-12-04T19:00:00Z] wine C:\\Games\\game.exe\n\n[2026-12-04T20:00:00Z] exited with code 1 after 3600 seconds\n")?.isProblem == false)
        // A clean exit at once, as a launcher hands over to its running copy.
        #expect(ProblemReport.outcome(of: "[2026-12-04T19:00:00Z] wine C:\\Steam\\steam.exe -applaunch 220\n\n[2026-12-04T19:00:01Z] exited with code 0 after 1 second\n")?.isProblem == false)
        // Nothing Portnaut started.
        #expect(ProblemReport.outcome(of: "[2026-12-04T19:00:00Z] wineserver -w\n\n[2026-12-04T19:00:01Z] exited with code 0 after 0 seconds\n") == nil)
        #expect(ProblemReport.outcome(of: "") == nil)
    }

    @Test func testLauncherSessionsAreJudgedByTheGame() {
        // Steam restarts itself: its first process exits with 42 at once. Not a problem.
        let restart = ProblemReport.outcome(of: "[2026-12-04T19:00:00Z] wine C:\\Program Files (x86)\\Steam\\steam.exe -applaunch 271590\n\n[2026-12-04T19:00:02Z] exited with code 42 after 2 seconds\n")!
        #expect(!restart.isProblem(expected: ["steam.exe", "GTA5.exe"], launcherSession: true))
        // A web helper of the launcher crashing during a long session: not the game.
        let helper = """
        [2026-12-04T19:00:00Z] wine C:\\Program Files (x86)\\Steam\\steam.exe -applaunch 271590

        [2026-12-04T19:00:02Z] exited with code 42 after 2 seconds
        wine: Unhandled page fault on read access to 00000010 at address 7B012345 (thread 0420), starting debugger...

        [2026-12-04T21:00:00Z] Crash details from Wine's debugger:
        Unhandled exception: page fault on read access to 0x00000010 in 32-bit code (0x7b012345).
        Threads:
        00000410 (D) C:\\Program Files (x86)\\Steam\\bin\\cef\\cef.win7x64\\steamwebhelper.exe
        \t00000420    0 <==
        """
        let helperOutcome = ProblemReport.outcome(of: helper)!
        #expect(helperOutcome.crashedPrograms == ["steamwebhelper.exe"])
        #expect(!helperOutcome.isProblem(expected: ["steam.exe", "GTA5.exe"], launcherSession: true))
        // The game itself crashing in the launcher's session is.
        let game = helper.replacingOccurrences(of: "C:\\Program Files (x86)\\Steam\\bin\\cef\\cef.win7x64\\steamwebhelper.exe", with: "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Grand Theft Auto V\\GTA5.exe")
        #expect(ProblemReport.outcome(of: game)!.isProblem(expected: ["steam.exe", "gta5.exe"], launcherSession: true))
        // Without crash details (a bottle not yet set up for them), a launcher session's crash line
        // could be any helper's: only a direct program's counts.
        let bare = "[t] wine C:\\Steam\\steam.exe\nwine: Unhandled page fault on read access to 00000000 at address 00401000 (thread 0024), starting debugger...\n"
        #expect(!ProblemReport.outcome(of: bare)!.isProblem(expected: ["steam.exe"], launcherSession: true))
        #expect(ProblemReport.outcome(of: bare)!.isProblem)
        // A game started directly whose own pre-launcher starts the program that crashes: counts.
        let child = "[t] wine C:\\Games\\Tycoon\\Launcher.exe\nwine: Unhandled page fault on read access to 00000000 at address 00401000 (thread 0024), starting debugger...\n00000030 (D) C:\\Games\\Tycoon\\Game.exe\n"
        #expect(ProblemReport.outcome(of: child)!.isProblem(expected: ["Launcher.exe"], launcherSession: false))
    }

    /// From a real report (December 2026): Ubisoft Connect ended itself with a fast fail about 25 seconds
    /// after starting, with or without the game, and Wine's debugger never started.
    @Test func testFastFailCrashesAreNoticed() {
        let game = """
        [2026-12-08T22:10:49Z] wine C:\\Program Files (x86)\\Ubisoft\\Ubisoft Game Launcher\\games\\Tom Clancy's The Division\\TheDivision.exe
        msync: up and running.

        [2026-12-08T22:10:54Z] exited with code 0 after 4 seconds

        [2026-12-08T22:10:54Z] wineserver -w
        0120:err:kerberos:kerberos_LsaApInitializePackage no Kerberos support, expect problems
        012c:err:seh:NtRaiseException Unhandled exception code c0000409 flags 1 addr 0x1302623

        [2026-12-08T22:11:18Z] exited with code 0 after 24 seconds
        """
        let outcome = ProblemReport.outcome(of: game)!
        #expect(outcome.program == "TheDivision.exe")
        #expect(outcome.crashLine == "exception code c0000409 flags 1 addr 0x1302623")
        #expect(outcome.crashedPrograms.isEmpty)
        #expect(outcome.sessionSeconds == 29)
        // The game started directly: any crash in its session counts.
        #expect(outcome.isProblem(expected: ["TheDivision.exe"], launcherSession: false))
        // Ubisoft Connect opened on its own, the whole session over in half a minute: the launcher went down.
        let launcher = game.replacingOccurrences(of: "games\\Tom Clancy's The Division\\TheDivision.exe", with: "UbisoftConnect.exe --in-process-gpu")
        #expect(ProblemReport.outcome(of: launcher)!.isProblem(expected: ["UbisoftConnect.exe"], launcherSession: true))
        // A fast fail somewhere in a launcher session that ran for two hours: likely a helper, not reported.
        let long = launcher.replacingOccurrences(of: "[2026-12-08T22:11:18Z] exited", with: "[2026-12-09T00:11:18Z] exited")
        #expect(!ProblemReport.outcome(of: long)!.isProblem(expected: ["UbisoftConnect.exe"], launcherSession: true))
    }

    @Test func testRedactsUbisoftAccountIdsButNotGameIds() {
        let text = """
        AccountStartupUser.cpp (238)                     User: 8d0c2c2b-b68d-49fd-a40d-5a1b2c3d4e5f
        GET https://public-ubiservices.ubi.com/v1/profiles/8d0c2c2b-b68d-49fd-a40d-5a1b2c3d4e5f/stats
        Game wasn't found in cache (space ID: 0d2ae42d-4c27-4cb7-af6c-2099062302bb)
        """
        let redacted = ProblemReport.redact(text, home: "", userName: "sam")
        #expect(!redacted.contains("8d0c2c2b"))
        #expect(redacted.contains("User: [removed]"))
        #expect(redacted.contains("/v1/profiles/[removed]/stats"))
        #expect(redacted.contains("space ID: 0d2ae42d-4c27-4cb7-af6c-2099062302bb"))
    }

    /// A failure before Prepare writes anything (Rosetta missing, a failed download) still reaches the
    /// report: the message Portnaut showed goes into setup.log, in a data folder that may not exist yet.
    @Test func testShownMessagesGoIntoSetupLog() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("portnaut-shown-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let service = WineService(paths: PortnautPaths(root: root), metalShim: nil)
        let date = ISO8601DateFormatter().date(from: "2026-12-11T11:54:00Z")!
        service.logShown(WineService.rosettaMissing, date: date)
        service.logShown("The download server returned an error. Check your connection and retry.", date: date)
        let log = try String(contentsOf: service.paths.setupLog, encoding: .utf8)
        #expect(log == "\n[2026-12-11T11:54:00Z] Portnaut showed: \(WineService.rosettaMissing)\n\n[2026-12-11T11:54:00Z] Portnaut showed: The download server returned an error. Check your connection and retry.\n")
    }

    @Test func testLongRunningTimesAreInMinutes() {
        var outcome = SessionOutcome(program: "game.exe")
        outcome.crashLine = "page fault"
        outcome.seconds = 5400
        #expect(outcome.explanation(name: "Game") == "Game stopped working 90 minutes after it started.")
        outcome.seconds = nil
        #expect(outcome.explanation(name: "Game") == "Game stopped working.")
    }

    @Test func testInstallerPackageIsNamed() {
        let outcome = ProblemReport.outcome(of: "[2026-11-21T21:59:30Z] wine msiexec /i H:\\Mall3.msi\n\n[2026-11-21T21:59:33Z] exited with code 1603 after 3 seconds\n")
        #expect(outcome?.program == "Mall3.msi")
        #expect(outcome?.isProblem == true)
    }

    @Test func testArgumentsAfterTheProgramAreIgnored() {
        #expect(ProblemReport.command(in: "[t] wine C:\\Program Files (x86)\\Steam\\steam.exe -applaunch 271590") == "steam.exe")
        #expect(ProblemReport.command(in: "[t] wine H:\\setup.exe") == "setup.exe")
        #expect(ProblemReport.command(in: "[t] wineserver -w") == nil)
        #expect(ProblemReport.command(in: "msync: up and running.") == nil)
    }

    // MARK: - Wine's crash details

    @Test func testCrashRegistrySendsDetailsToTheBottle() {
        let registry = ProblemReport.crashRegistry
        #expect(registry.contains("\"ShowCrashDialog\"=dword:00000000"))
        // .reg files escape backslashes: C:\windows\system32\cmd.exe is written C:\\windows\\system32\\cmd.exe.
        #expect(registry.contains(#""Debugger"="C:\\windows\\system32\\cmd.exe /c C:\\windows\\system32\\winedbg.exe --auto %ld %ld >> C:\\Portnaut\\crash.log 2>&1""#))
        #expect(registry.contains(#"[HKEY_LOCAL_MACHINE\Software\Wow6432Node\Microsoft\Windows NT\CurrentVersion\AeDebug]"#))
        #expect(registry.contains("syswow64\\\\winedbg.exe"))
        #expect(WineService.profile(for: Bottle(id: "test", name: "Test", renderer: .dxmt)).contains(registry))
    }

    @Test func testCrashDetailsLeaveOutMacLibraries() {
        let details = "WineDbg attached to pid 0020\r\nUnhandled exception: page fault on read access to 0x00000000 in wow64 32-bit code (0x00401000).\r\nBacktrace:\r\n=>0 0x00401000 EntryPoint() in crashme (0x0022ff68)\r\nModules:\r\nPE-Wine        140000000-       14000b000       COFF            rundll32\r\nMach-O         200000000-       200004000       Deferred        <wine-loader>\r\nMach-O^     7ff81085c000-    7ff81085c400       Deferred        libobjc.a.dylib\r\n"
        let trimmed = ProblemReport.trimmedCrashDetails(details)
        #expect(trimmed.contains("=>0 0x00401000 EntryPoint() in crashme"))
        #expect(trimmed.contains("rundll32"))
        #expect(!trimmed.contains("Mach-O"))
        #expect(!trimmed.contains("\r"))
    }

    // MARK: - Personal details

    @Test func testRedactsUserNamesInEveryPathForm() {
        let text = """
        tar -xf /Users/alex/Library/Application Support/Portnaut/Downloads/engine.tar.gz
        C:\\users\\alex\\AppData\\Local\\EpicGamesLauncher
        Z:\\Users\\alex\\Downloads\\setup.exe
        drive_c/users/alex/Documents
        C:\\USERS\\ALEX
        C:\\users\\alexander\\file
        """
        let redacted = ProblemReport.redact(text, home: "/Users/alex", userName: "alex")
        #expect(redacted.contains("tar -xf ~/Library/Application Support"))
        #expect(redacted.contains("C:\\users\\[user]\\AppData"))
        #expect(redacted.contains("Z:\\Users\\[user]\\Downloads"))
        #expect(redacted.contains("drive_c/users/[user]/Documents"))
        #expect(redacted.contains("C:\\USERS\\[user]"))
        // Only the whole name: another folder that starts with it stays.
        #expect(redacted.contains("C:\\users\\alexander\\file"))
        #expect(!redacted.lowercased().contains("users\\alex\\"))
    }

    @Test func testRedactsEmailsSecretsAndNames() {
        let text = """
        LogEOSAuth: Logged in as alex.doe@example.com
        LogOnline: AccountId=0123456789abcdef0123456789abcdef DisplayName: AlexD
        access_token=eg1~abc.def password: hunter2 "sessionid":"xyz"
        Computer: Alexs-MacBook-Air, owner Alex Doe
        page fault on read access to 00000000
        """
        let redacted = ProblemReport.redact(text, home: "/Users/alex", userName: "alex", fullName: "Alex Doe", hostName: "Alexs-MacBook-Air")
        #expect(!redacted.contains("alex.doe@example.com"))
        #expect(redacted.contains("[email]"))
        #expect(!redacted.contains("0123456789abcdef0123456789abcdef"))
        #expect(!redacted.contains("AlexD"))
        #expect(!redacted.contains("eg1~abc.def"))
        #expect(!redacted.contains("hunter2"))
        #expect(!redacted.contains("xyz"))
        #expect(!redacted.contains("Alex Doe"))
        #expect(!redacted.contains("Alexs-MacBook-Air"))
        // What helps find the problem stays.
        #expect(redacted.contains("page fault on read access to 00000000"))
    }

    @Test func testRedactsBearerTokensLoginIdsAndTheBareUserName() {
        // Shapes from a real Epic Games Launcher log, values made up.
        let text = """
        Authorization: Bearer eg1~abcdef.ghijkl
        LogInit: User: sam
        LogInit: UE_USERDIR=C:/users/sam/AppData/Local/EpicGamesLauncher/Saved/Config/Windows
        GoToUrl('/id/login?loginId=6d1f0a2b-fc3a-4154-861e-58aa00bb11cc')
        LogPortal: namespace 0123456789abcdef0123456789abcdef
        """
        let redacted = ProblemReport.redact(text, home: "/Users/sam", userName: "sam")
        #expect(!redacted.contains("eg1~abcdef.ghijkl"))
        #expect(!redacted.contains("sam"))
        #expect(redacted.contains("User: [user]"))
        #expect(redacted.contains("C:/users/[user]/AppData"))
        #expect(!redacted.contains("6d1f0a2b-fc3a"))
        // Status words after a function name that ends in a key stay.
        #expect(ProblemReport.redact("LogOnlineIdentity: OSS: AcquireDedicatedRefreshToken: Requesting exchange code", home: "", userName: "sam") == "LogOnlineIdentity: OSS: AcquireDedicatedRefreshToken: Requesting exchange code")
        // Game catalogue ids stay: they say which game it was.
        #expect(redacted.contains("0123456789abcdef0123456789abcdef"))
        // A user name that is a common word is only removed from paths.
        #expect(ProblemReport.redact("C:\\users\\player\\x and the player died", home: "", userName: "player") == "C:\\users\\[user]\\x and the player died")
    }

    // MARK: - Sizes and layout

    @Test func testCappedKeepsTheNewestLinesAndDropsNoise() {
        let log = (1...2000).map { "line \($0)" }.joined(separator: "\n") + "\n\tVK_KHR_swapchain v70\nlast line"
        let capped = ProblemReport.capped(log, maxBytes: 1000)
        #expect(capped.hasPrefix("[Earlier lines left out"))
        #expect(capped.hasSuffix("last line"))
        #expect(!capped.contains("VK_KHR_swapchain"))
        #expect(capped.utf8.count < 1100)
        // Every kept line is whole.
        #expect(capped.split(separator: "\n").dropFirst().allSatisfy { $0.hasPrefix("line ") || $0 == "last line" })
        #expect(ProblemReport.capped("short log", maxBytes: 1000) == "short log")
    }

    @Test func testReportLayoutAndMail() {
        let text = ProblemReport.text(summary: "Portnaut 0.14.0\n", parts: [.init("Bottles", "Steam (steam)"), .init("Empty", ""), .init("session.log", "lines")])
        #expect(text == "Portnaut 0.14.0\n\n\n===== Bottles =====\n\nSteam (steam)\n\n\n===== session.log =====\n\nlines\n")
        let date = DateComponents(calendar: Calendar(identifier: .gregorian), timeZone: .current, year: 2026, month: 12, day: 4, hour: 19, minute: 32).date!
        #expect(ProblemReport.fileName(date: date) == "Portnaut report 2026-12-04 1932.txt")
        #expect(ProblemReport.mailSubject(version: "0.14.0", program: "Mall Tycoon 3") == "Portnaut 0.14.0 problem: Mall Tycoon 3")
        #expect(ProblemReport.mailSubject(version: "0.14.0", program: nil) == "Portnaut 0.14.0 problem")
    }

    @Test func testGeneralMIDISoundBank() {
        let bank = WindowsComponent.gmdls
        #expect(bank.dllOverrides.isEmpty)
        #expect(bank.downloads.count == 1)
        let download = bank.downloads[0]
        // The Internet Archive's copy of Microsoft's own link, pinned to Microsoft's original file.
        #expect(download.url.host == "web.archive.org")
        #expect(download.url.absoluteString.hasSuffix("https://download.microsoft.com/download/3/9/7/3972f80c-5711-4e14-9483-959d48a2d03b/directx_apr2006_redist.exe"))
        #expect(download.sha256 == "dd8c3d401efe4561b67bd88475201b2f62f43cd23e4acc947bb34a659fa74952")
        #expect(bank.downloadSource.contains("Internet Archive"))
        #expect(WindowsComponent.d3dx.downloadSource == "from Microsoft")
        // The line Wine's DirectMusic wrote just before Mall Tycoon 3 crashed.
        #expect("011c:err:dmloader:get_system_default_gm_path Unable to find system path, default collection will not be available".contains(WindowsComponent.missingGeneralMIDILine))
    }

    /// A Steam bottle already had a newer Visual C++ runtime: its installer said 1638, Wine passed on 102,
    /// and Portnaut called the install a failure (December 2026).
    @Test func installerSuccessCodesSurviveWine() {
        for code: Int32 in [0, 1638, 1641, 3010, 102, 105, 194] {
            #expect(WindowsComponent.isAcceptedExitCode(code), "\(code)")
        }
        for code: Int32 in [1, 2, 5, 1603, 67, 101, 255] {
            #expect(!WindowsComponent.isAcceptedExitCode(code), "\(code)")
        }
    }

    /// A Steam game with "Ticket" at the end of its name lost "Program" from its path in the bottle listing,
    /// taken for a ticket's value (December 2026). Portnaut's own text is not searched for secrets.
    @Test func portnautsOwnTextKeepsWordsAfterKeyNames() {
        let listing = "  Quill’s Last Ticket: Program Files (x86)/Steam/steamapps/common/Quills Last Ticket/LastTicket.exe"
        #expect(ProblemReport.redact(listing, home: "", userName: "sam", secrets: false) == listing)
        #expect(ProblemReport.redact(listing, home: "", userName: "sam").contains("[removed]"))
        // Names and emails still go.
        #expect(ProblemReport.redact("Alex Doe, alex@example.com", home: "", userName: "sam", fullName: "Alex Doe", secrets: false) == "[name], [email]")
        let report = ProblemReport.text(summary: "Portnaut 0.15.1", parts: [
            .init("Bottles", listing, fromPortnaut: true),
            .init("session.log", "steam: ticket=abc123", fromPortnaut: false),
        ]) { text, secrets in ProblemReport.redact(text, home: "", userName: "sam", secrets: secrets) }
        #expect(report.contains("Ticket: Program Files"))
        #expect(report.contains("ticket=[removed]") && !report.contains("abc123"))
    }

    /// One problem came as two reports minutes apart (December 2026): the window offers the first again.
    @Test func theLastReportIsOfferedForTwoDays() throws {
        let made = Date(timeIntervalSince1970: 1_800_000_000)
        let report = MadeReport(path: "/Users/sam/Downloads/Portnaut report 2026-12-04 1932.txt", date: made, program: "Quill’s Last Ticket", note: "It closed", version: "0.15.1")
        #expect(report.fileName == "Portnaut report 2026-12-04 1932.txt")
        #expect(report.isRecent(at: made.addingTimeInterval(240)) && report.isRecent(at: made))
        #expect(!report.isRecent(at: made.addingTimeInterval(3 * 86400)) && !report.isRecent(at: made.addingTimeInterval(-60)))
        #expect(try JSONDecoder().decode(MadeReport.self, from: JSONEncoder().encode(report)) == report)
    }

    /// Sikarugir's v1.0 release dropped Template 1.0.11 in December 2026, and every first Prepare got a 404.
    @Test func testBuiltInDownloadsAvoidSikarugirsChangingRelease() {
        let support = DownloadArtifact.support
        #expect(support.url.absoluteString == "https://github.com/gauthierpiarrette/highball-engine/releases/download/inputs-sikarugir-v1.0/Template-1.0.11.tar.xz")
        #expect(support.sha256 == "9fa15479e7ff6abd99c1d07be285fb95f41fc6991586502427152b1f7d6ccb8a")
        for part in RuntimeSet.builtIn.components {
            #expect(!part.url.absoluteString.contains("Sikarugir-App/Template/releases/download"))
        }
    }

    @Test func testEpicLogIsIncluded() {
        #expect(Launcher.epic.diagnosticLogs == ["users/*/AppData/Local/EpicGamesLauncher/Saved/Logs/EpicGamesLauncher.log"])
        #expect(Launcher.ubisoft.diagnosticLogs.first == "Program Files (x86)/Ubisoft/Ubisoft Game Launcher/logs/launcher_log.txt")
        #expect(Launcher.steam.diagnosticLogs.isEmpty)
        // A Ubisoft game from Steam runs Connect in the Steam bottle, so its logs are looked for there too.
        #expect(Launcher.diagnosed(in: Bottle(id: "s", name: "S", launcher: .steam, renderer: .dxmt)) == [.steam, .ubisoft])
        #expect(Launcher.diagnosed(in: Bottle(id: "u", name: "U", launcher: .ubisoft, renderer: .dxmt)) == [.ubisoft])
        #expect(Launcher.diagnosed(in: Bottle(id: "g", name: "G", renderer: .dxmt)) == [.ubisoft])
    }

    @Test func testMacDetails() {
        let mac = MacDetails.current()
        #expect(mac.model.hasPrefix("Mac") || mac.model.hasPrefix("VirtualMac"))
        #expect(mac.chip.contains("Apple"))
        #expect(mac.memory.hasSuffix("GB"))
    }
}
