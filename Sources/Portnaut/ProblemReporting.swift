import AppKit
import SwiftUI
import PortnautCore

/// A report saved to Downloads, waiting to be emailed.
struct SavedReport: Identifiable, Equatable {
    let id = UUID()
    var file: URL
    var subject: String
    /// What the person typed about what they were doing, repeated in the email.
    var note = ""
}

/// What a session was started for, which decides what counts as a problem in it.
enum SessionKind {
    /// A program or installer started directly.
    case program
    /// A launcher opened on its own.
    case launcher
    /// A game from the library, started directly or through its launcher.
    case game(Game)
}

/// A program that crashed or closed with an error soon after it started, offered for a report.
struct ProblemNotice: Identifiable, Equatable {
    let id = UUID()
    /// The library name when the program is in the library, else its file name.
    var name: String
    var bottleID: String
    var outcome: SessionOutcome
    /// The session's own lines in session.log, Wine's crash details included.
    var lines: String
    var date = Date()
    /// A Windows component the log says the program looked for and the bottle lacks, offered in the alert.
    var missingComponent: WindowsComponent?
}

extension AppModel {
    // MARK: - Noticing problems

    /// After a session: a crash of the program or game it was about, or a program's error exit
    /// within half a minute, becomes a notice with a Report a Problem button. A session the person
    /// stopped is not a problem, and neither is a launcher's helper crashing.
    func checkSession(_ bottle: Bottle, since offset: UInt64, kind: SessionKind = .program) -> ProblemNotice? {
        guard !wasStopped(bottle) else { return nil }
        let lines = service.sessionLines(since: offset)
        guard var outcome = ProblemReport.outcome(of: lines) else { return nil }
        var expected = [outcome.program]
        var launcherSession = false
        switch kind {
        case .program: break
        case .launcher: launcherSession = true
        case .game(let game):
            expected.append(game.programName)
            launcherSession = game.startsThroughLauncher
        }
        guard outcome.isProblem(expected: expected, launcherSession: launcherSession) else { return nil }
        let current = library.bottle(bottle.id) ?? bottle
        let culprit = outcome.crashedPrograms.first { crashed in expected.contains { $0.caseInsensitiveCompare(crashed) == .orderedSame } } ?? outcome.program
        // The first process's running time is not the game's when a launcher started the game.
        if culprit.caseInsensitiveCompare(outcome.program) != .orderedSame { outcome.seconds = nil }
        let name: String
        if let game = current.games.first(where: { $0.programName.caseInsensitiveCompare(culprit) == .orderedSame }) { name = game.name }
        else if case .game(let game) = kind, game.programName.caseInsensitiveCompare(culprit) == .orderedSame { name = game.name }
        else if let launcher = current.launcher, (launcher.executable as NSString).lastPathComponent.caseInsensitiveCompare(culprit) == .orderedSame { name = launcher.title }
        else { name = (culprit as NSString).deletingPathExtension }
        var notice = ProblemNotice(name: name, bottleID: bottle.id, outcome: outcome, lines: lines)
        // Wine's DirectMusic found no General MIDI sound bank (Mall Tycoon 3 crashed right after this line).
        if lines.contains(WindowsComponent.missingGeneralMIDILine), current.components[WindowsComponent.gmdls.rawValue] == nil { notice.missingComponent = .gmdls }
        return notice
    }

    // MARK: - Writing the report

    /// The whole report: the Mac, Portnaut and every bottle, the problem's own session when there
    /// is one, then the logs, with personal details removed. `note` is what the person typed about
    /// what they were doing.
    func reportText(for notice: ProblemNotice?, note: String = "") -> String {
        let paths = service.paths
        let mac = MacDetails.current()
        var summary = "Portnaut \(Publisher.version)\nmacOS: \(ProcessInfo.processInfo.operatingSystemVersionString)\nMac: \(mac.summary)\n"
        summary += "Free space: \(freeSpace)\nRosetta: \(WineService.rosettaInstalled ? "installed" : "NOT installed")\n"
        summary += "Runtime: \(installedRuntime?.summary ?? "not prepared")\nRuntime ready: \(runtimeReady)\n"
        if let lastStarted { summary += "Last game started: \(lastStarted)\n" }
        if let notice {
            summary += "\nProblem: \(notice.outcome.explanation(name: notice.name))"
            if let crash = notice.outcome.crashLine { summary += "\nWine: Unhandled \(crash)" }
            summary += "\nProgram: \(notice.outcome.program), bottle \(notice.bottleID), \(notice.date.formatted(date: .abbreviated, time: .standard))\n"
        }
        var parts: [ProblemReport.Part] = []
        let note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty { parts.append(.init("What I was doing", note, fromPortnaut: true)) }
        // What the person saw, newest last: the message behind a report sent from an error alert.
        parts.append(.init("Messages Portnaut showed since it opened", shownMessages.map { "[\($0.date.formatted(date: .abbreviated, time: .standard))] \($0.text)" }.joined(separator: "\n"), fromPortnaut: true))
        parts.append(.init("Bottles", library.bottles.map(bottleDescription).joined(separator: "\n\n"), fromPortnaut: true))
        if let notice { parts.append(.init("The session that went wrong", ProblemReport.capped(notice.lines, maxBytes: 300_000))) }
        for log in [paths.sessionLog, paths.setupLog] {
            guard let content = try? String(contentsOf: log, encoding: .utf8) else { continue }
            parts.append(.init(log.lastPathComponent, ProblemReport.capped(content, maxBytes: log == paths.sessionLog ? 500_000 : 200_000)))
        }
        // Launchers' own logs, which say what they tried when they show an error of their own.
        for bottle in library.bottles {
            guard let launcher = bottle.launcher else { continue }
            for relative in launcher.diagnosticLogs {
                guard let url = paths.bottle(bottle).url(for: relative), let content = try? String(contentsOf: url, encoding: .utf8) else { continue }
                parts.append(.init("\(launcher.title) \(url.lastPathComponent) in \(bottle.name)", ProblemReport.capped(content, maxBytes: 150_000)))
            }
        }
        let host = ProcessInfo.processInfo.hostName.split(separator: ".").first.map(String.init) ?? ""
        return ProblemReport.text(summary: summary, parts: parts) { text, secrets in
            ProblemReport.redact(text, home: NSHomeDirectory(), userName: NSUserName(), fullName: NSFullUserName(), hostName: host, secrets: secrets)
        }
    }

    private func bottleDescription(_ bottle: Bottle) -> String {
        var lines = ["\(bottle.name) (\(bottle.id)): \(bottle.launcher?.title ?? "no launcher"); \(bottle.renderer.title), recommended \(recommendations[bottle.id]?.renderer.title ?? "?"); easy mode \(bottle.easyMode ? "on" : "off"); \(bottle.windowsVersion.title); High Resolution \(bottle.highResolution ? "on" : "off"); MSync \(bottle.msync ? "on" : "off"); frame limit \(bottle.options.frameRateLimit.map { "\($0) fps" } ?? "off"); HUD and latency log \(bottle.options.performanceHUD ? "on" : "off"); frame queue \(bottle.options.reduceFrameQueue ? "reduced" : "default")"]
        let components = WindowsComponent.allCases.filter { bottle.components[$0.rawValue] != nil }.map(\.rawValue)
        lines.append("  Components: \(components.isEmpty ? "none" : components.joined(separator: ", "))")
        // Variable names only: their values could hold anything.
        if !bottle.environment.isEmpty { lines.append("  Environment: \(bottle.environment.keys.sorted().joined(separator: ", "))") }
        for game in bottle.games {
            var settings: [String] = []
            if let version = game.windowsVersion { settings.append(version.title) }
            if !game.dllOverrides.isEmpty { settings.append("DLLs " + game.dllOverrides.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value.rawValue)" }.joined(separator: ",")) }
            if !game.environment.isEmpty { settings.append("environment " + game.environment.keys.sorted().joined(separator: ",")) }
            if game.startsThroughLauncher { settings.append("through \(bottle.launcher?.title ?? "launcher")") }
            else if game.startsDirectly { settings.append("starts directly, not through \(bottle.launcher?.title ?? "launcher")") }
            lines.append("  \(game.name): \(game.executable)" + (settings.isEmpty ? "" : " (\(settings.joined(separator: "; ")))"))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Sending it

    /// Saves the report to Downloads, shows it in Finder, and says where it is and where to send it
    /// (savedReport), with a button that opens an email. Nothing is sent until the person sends it.
    func sendProblemReport(for notice: ProblemNotice?, note: String = "") {
        // Launch argument for checking reports without opening Finder or mail: -PortnautReportFolder <folder>
        let testFolder = UserDefaults.standard.string(forKey: "PortnautReportFolder").map { URL(fileURLWithPath: $0, isDirectory: true) }
        let folder = testFolder ?? FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSHomeDirectory())
        var file = folder.appendingPathComponent(ProblemReport.fileName())
        var copy = 2
        while FileManager.default.fileExists(atPath: file.path) {
            file = folder.appendingPathComponent(ProblemReport.fileName().replacingOccurrences(of: ".txt", with: " \(copy).txt")); copy += 1
        }
        do { try reportText(for: notice, note: note).write(to: file, atomically: true, encoding: .utf8) }
        catch { self.error = "Portnaut could not save the report: \(error.localizedDescription)"; return }
        if testFolder == nil { NSWorkspace.shared.activateFileViewerSelecting([file]) }
        savedReport = SavedReport(file: file, subject: ProblemReport.mailSubject(version: Publisher.version, program: notice?.name), note: note)
    }

    /// Write Email in the Report saved alert. Apple Mail, when it is the mail app, gets the report
    /// attached; any other gets a new message whose text asks to attach it. People who use mail in a
    /// browser have the file and the address in the alert itself.
    func writeReportEmail(_ report: SavedReport) {
        let mailApp = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "mailto:\(Publisher.supportEmail)")!)
        if let mailApp, Bundle(url: mailApp)?.bundleIdentifier == "com.apple.mail", let service = NSSharingService(named: .composeEmail) {
            service.recipients = [Publisher.supportEmail]
            service.subject = report.subject
            let body = ProblemReport.mailBody(fileName: report.file.lastPathComponent, attached: true, note: report.note)
            if service.canPerform(withItems: [body, report.file]) { service.perform(withItems: [body, report.file]); return }
        }
        var mail = URLComponents()
        mail.scheme = "mailto"
        mail.path = Publisher.supportEmail
        mail.queryItems = [URLQueryItem(name: "subject", value: report.subject),
                           URLQueryItem(name: "body", value: ProblemReport.mailBody(fileName: report.file.lastPathComponent, attached: false, note: report.note))]
        if let url = mail.url { NSWorkspace.shared.open(url) }
    }
}

/// The alert after a program crashes, and the one Report a Problem shows before making a report.
struct ProblemAlerts: ViewModifier {
    @ObservedObject var model: AppModel
    static func message(for notice: ProblemNotice) -> String {
        let what = notice.outcome.explanation(name: notice.name)
        if let component = notice.missingComponent {
            return "\(what) It looked for Windows’ \(component.title), which this bottle doesn’t have: older games play their music with it. Install it, then start \(notice.name) again. \(component.title) is Microsoft software under Microsoft’s licence terms; Portnaut downloads it \(component.downloadSource), so by installing it you accept those terms."
        }
        return "\(what) A report helps find out why: Portnaut saves one to your Downloads folder for you to email to \(Publisher.name). Your name, email addresses and passwords are left out, and nothing is sent unless you send it."
    }
    func body(content: Content) -> some View {
        content
            .alert(model.problem.map { $0.outcome.headline(name: $0.name) } ?? "", isPresented: Binding(get: { model.problem != nil }, set: { if !$0 { model.problem = nil } }), presenting: model.problem) { notice in
                if let component = notice.missingComponent, let bottle = model.library.bottle(notice.bottleID) {
                    Button("Accept and Install") { model.problem = nil; model.installComponent(component, in: bottle) }
                }
                Button("Report a Problem…") { model.problem = nil; model.lastProblem = notice; model.confirmingReport = true }
                Button("OK", role: .cancel) { model.problem = nil }
            } message: { notice in
                Text(Self.message(for: notice))
            }
            .alert("Report saved", isPresented: Binding(get: { model.savedReport != nil }, set: { if !$0 { model.savedReport = nil } }), presenting: model.savedReport) { report in
                Button("Write Email") { model.writeReportEmail(report) }
                Button("Copy Address") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(Publisher.supportEmail, forType: .string) }
                Button("Done", role: .cancel) {}
            } message: { report in
                Text("Portnaut saved “\(report.file.lastPathComponent)” in your Downloads folder. Email it to \(Publisher.supportEmail), with a line about what you were doing: Write Email starts the message, or attach it in the mail you use.")
            }
            .alert("Report a Problem", isPresented: $model.confirmingReport) {
                TextField("What were you doing? (optional)", text: $model.reportNote)
                Button("Create Report") { model.sendProblemReport(for: model.lastProblem, note: model.reportNote); model.reportNote = "" }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Say in a line what you were doing, such as the game you started and what you saw. Portnaut saves a report to your Downloads folder for you to email to \(Publisher.name). It holds Portnaut’s logs and settings, with your name, email addresses, passwords and tokens left out, and you can read it first. Nothing is sent unless you send it.")
            }
    }
}
