import AppKit
import SwiftUI
import PortnautCore

/// What the Report a Problem window was opened for.
struct ReportDraft: Identifiable {
    let id = UUID()
    /// The crash or error exit it is about, if Portnaut noticed one.
    var notice: ProblemNotice?
    /// Else the message Portnaut had just shown.
    var message: String?
    /// The report made shortly before, if any: the window offers that one first.
    var earlier: MadeReport?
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
    /// what happened, `earlier` the report they made shortly before this one.
    func reportText(for notice: ProblemNotice?, note: String = "", earlier: MadeReport? = nil) -> String {
        let paths = service.paths
        let mac = MacDetails.current()
        var summary = "Portnaut \(Publisher.version)\nmacOS: \(ProcessInfo.processInfo.operatingSystemVersionString)\nMac: \(mac.summary)\n"
        summary += "Free space: \(freeSpace)\nRosetta: \(WineService.rosettaInstalled ? "installed" : "NOT installed")\n"
        summary += "Runtime: \(installedRuntime?.summary ?? "not prepared")\nRuntime ready: \(runtimeReady)\n"
        if let lastStarted { summary += "Last game started: \(lastStarted)\n" }
        if let earlier { summary += "Report before this one: \(earlier.fileName)\n" }
        if let notice {
            summary += "\nProblem: \(notice.outcome.explanation(name: notice.name))"
            if let crash = notice.outcome.crashLine { summary += "\nWine: Unhandled \(crash)" }
            summary += "\nProgram: \(notice.outcome.program), bottle \(notice.bottleID), \(notice.date.formatted(date: .abbreviated, time: .standard))\n"
        }
        var parts: [ProblemReport.Part] = []
        let note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty { parts.append(.init("What happened", note, fromPortnaut: true)) }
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
            for launcher in Launcher.diagnosed(in: bottle) {
                for relative in launcher.diagnosticLogs {
                    guard let url = paths.bottle(bottle).url(for: relative), let content = try? String(contentsOf: url, encoding: .utf8) else { continue }
                    parts.append(.init("\(launcher.title) \(url.lastPathComponent) in \(bottle.name)", ProblemReport.capped(content, maxBytes: launcher == bottle.launcher ? 150_000 : 50_000)))
                }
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

    /// Opens the Report a Problem window. From a menu or the Diagnostics page it is about the latest
    /// problem, if there was one; from an error alert, about the message in it.
    func reportProblem(_ notice: ProblemNotice? = nil, message: String? = nil) {
        // A report no longer in Downloads can't be sent again, so it isn't offered.
        let earlier = lastReport.flatMap { $0.isRecent() && FileManager.default.fileExists(atPath: $0.path) ? $0 : nil }
        reporting = ReportDraft(notice: notice ?? (message == nil ? lastProblem : nil), message: message, earlier: earlier)
    }

    /// The last report made, kept across launches.
    var lastReport: MadeReport? {
        get { UserDefaults.standard.data(forKey: "PortnautLastReport").flatMap { try? JSONDecoder().decode(MadeReport.self, from: $0) } }
        set { UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "PortnautLastReport") }
    }

    /// Saves the report to Downloads. Nothing is sent until the person sends it.
    func saveReport(for notice: ProblemNotice?, note: String, earlier: MadeReport? = nil) -> Result<MadeReport, Error> {
        // Launch argument for checking reports without opening mail: -PortnautReportFolder <folder>
        let testFolder = UserDefaults.standard.string(forKey: "PortnautReportFolder").map { URL(fileURLWithPath: $0, isDirectory: true) }
        let folder = testFolder ?? FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSHomeDirectory())
        let name = ProblemReport.fileName()
        var file = folder.appendingPathComponent(name)
        var copy = 2
        while FileManager.default.fileExists(atPath: file.path) {
            file = folder.appendingPathComponent(name.replacingOccurrences(of: ".txt", with: " \(copy).txt")); copy += 1
        }
        do { try reportText(for: notice, note: note, earlier: earlier).write(to: file, atomically: true, encoding: .utf8) }
        catch { return .failure(error) }
        return .success(MadeReport(path: file.path, date: Date(), program: notice?.name, note: note, version: Publisher.version))
    }

    func reportSubject(_ report: MadeReport) -> String { ProblemReport.mailSubject(version: report.version, program: report.program) }

    /// Opens the email for a report: only what the person typed, with nothing added. Apple Mail, when it
    /// is the mail app, gets the report attached. Any other can't be given a file, so Finder shows it and
    /// the window asks to attach it. Returns whether the report is attached.
    func writeReportEmail(_ report: MadeReport) -> Bool {
        let file = URL(fileURLWithPath: report.path)
        // With -PortnautReportFolder (for checking reports) the email goes beside the report instead.
        if let folder = UserDefaults.standard.string(forKey: "PortnautReportFolder") {
            try? "\(reportSubject(report))\n\n\(report.note)\n".write(toFile: folder + "/email.txt", atomically: true, encoding: .utf8)
            return !UserDefaults.standard.bool(forKey: "PortnautOtherMailApp")
        }
        let mailApp = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "mailto:\(Publisher.supportEmail)")!)
        if let mailApp, Bundle(url: mailApp)?.bundleIdentifier == "com.apple.mail", let service = NSSharingService(named: .composeEmail) {
            service.recipients = [Publisher.supportEmail]
            service.subject = reportSubject(report)
            let items: [Any] = [report.note, file]
            if service.canPerform(withItems: items) { service.perform(withItems: items); return true }
        }
        var mail = URLComponents()
        mail.scheme = "mailto"
        mail.path = Publisher.supportEmail
        mail.queryItems = [URLQueryItem(name: "subject", value: reportSubject(report)), URLQueryItem(name: "body", value: report.note)]
        NSWorkspace.shared.activateFileViewerSelecting([file])
        if let url = mail.url { NSWorkspace.shared.open(url) }
        return false
    }
}

/// The alert after a program crashes. Its Report a Problem opens the window below.
struct ProblemAlerts: ViewModifier {
    @ObservedObject var model: AppModel
    static func message(for notice: ProblemNotice) -> String {
        let what = notice.outcome.explanation(name: notice.name)
        if let component = notice.missingComponent {
            return "\(what) It looked for Windows’ \(component.title), which this bottle doesn’t have: older games play their music with it. Install it, then start \(notice.name) again. \(component.title) is Microsoft software under Microsoft’s licence terms; Portnaut downloads it \(component.downloadSource), so by installing it you accept those terms."
        }
        return "\(what) A report helps \(Publisher.name) find out why. Nothing is sent unless you send it."
    }
    func body(content: Content) -> some View {
        content
            .alert(model.problem.map { $0.outcome.headline(name: $0.name) } ?? "", isPresented: Binding(get: { model.problem != nil }, set: { if !$0 { model.problem = nil } }), presenting: model.problem) { notice in
                if let component = notice.missingComponent, let bottle = model.library.bottle(notice.bottleID) {
                    Button("Accept and Install") { model.problem = nil; model.installComponent(component, in: bottle) }
                }
                Button("Report a Problem…") { model.problem = nil; model.reportProblem(notice) }
                Button("OK", role: .cancel) { model.problem = nil }
            } message: { notice in
                Text(Self.message(for: notice))
            }
    }
}

/// What the Report a Problem window holds while it is open.
@MainActor final class ReportState: ObservableObject {
    @Published var note = ""
    /// The report whose email was opened: the window's second page.
    @Published var made: MadeReport?
    /// Whether the email opened with the report attached.
    @Published var attached = true
    @Published var failure: String?
    /// The copy button pressed last.
    @Published var copied: String?
}

/// Report a Problem: asks what happened, then saves the report and opens the email in one step.
/// Afterwards it says that one email is enough, and has the email's parts for mail in a browser.
struct ReportSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let draft: ReportDraft
    @StateObject private var state = ReportState()
    @FocusState private var writing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let made = state.made { done(made) } else { question }
        }
        .padding(26).frame(width: 540).background(Palette.background)
    }

    private func small(_ text: String) -> some View {
        Text(text).font(.system(size: 12)).foregroundStyle(Palette.muted).fixedSize(horizontal: false, vertical: true)
    }
    private func when(_ date: Date) -> String {
        "\(date.formatted(.relative(presentation: .named))) (\(date.formatted(date: .omitted, time: .shortened)))"
    }

    @ViewBuilder private var question: some View {
        let words = state.note.trimmingCharacters(in: .whitespacesAndNewlines)
        Text("Report a Problem").font(.system(size: 22, weight: .medium, design: .rounded))
        if let previous = draft.earlier {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "envelope.badge").foregroundStyle(Palette.cyan).frame(width: 18)
                VStack(alignment: .leading, spacing: 8) {
                    Text("You made a report\(previous.program.map { " about \($0)" } ?? "") \(when(previous.date)).").font(.system(size: 12, weight: .semibold))
                        .fixedSize(horizontal: false, vertical: true)
                    small("If you sent it and this is the same problem, that one is enough. Send another only for a new problem, or to add something.")
                    Button("Open That Report") { state.made = previous }.font(.system(size: 12))
                }
                Spacer(minLength: 0)
            }
            .padding(14).background(Palette.card, in: RoundedRectangle(cornerRadius: 10))
        }
        if let about = draft.notice.map({ $0.outcome.explanation(name: $0.name) }) ?? draft.message {
            VStack(alignment: .leading, spacing: 3) {
                Text("The report includes this:").font(.system(size: 12, weight: .semibold))
                small(about).lineLimit(4)
            }
        }
        VStack(alignment: .leading, spacing: 6) {
            Text("What happened?").font(.system(size: 13, weight: .semibold))
            TextEditor(text: $state.note).font(.system(size: 13)).scrollContentBackground(.hidden).focused($writing)
                .padding(8).frame(height: 130)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.white.opacity(writing ? 0.3 : 0.12)))
                .overlay(alignment: .topLeading) {
                    if state.note.isEmpty {
                        Text("For example: I pressed Play, a black window opened for a few seconds and closed. I expected the game’s menu.")
                            .font(.system(size: 13)).foregroundStyle(Palette.muted.opacity(0.7)).padding(.horizontal, 13).padding(.vertical, 8).allowsHitTesting(false)
                    }
                }
                .accessibilityLabel("What happened?")
            small("A sentence is enough: what you did, what you saw, and what you expected.")
        }
        small("Portnaut adds its logs and settings, without your name, email addresses, passwords and tokens. The file is saved in Downloads, where you can read it. Nothing is sent until you press Send in your mail app.")
        if let failure = state.failure { Text(failure).font(.system(size: 12)).foregroundStyle(Palette.accent).fixedSize(horizontal: false, vertical: true) }
        HStack {
            Spacer()
            Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
            Button("Write Email") {
                switch model.saveReport(for: draft.notice, note: words, earlier: draft.earlier) {
                case .success(let report):
                    model.lastReport = report
                    state.made = report
                    state.attached = model.writeReportEmail(report)
                case .failure(let error): state.failure = "Portnaut could not save the report: \(error.localizedDescription)"
                }
            }
            .keyboardShortcut(.defaultAction).disabled(words.isEmpty)
        }
        .onAppear { writing = true }
    }

    @ViewBuilder private func done(_ report: MadeReport) -> some View {
        let reopened = report == draft.earlier
        Text(!state.attached ? "Attach the Report, Then Press Send" : reopened ? "Your Report" : "Now Press Send in Your Mail App").font(.system(size: 22, weight: .medium, design: .rounded))
        if !state.attached { Text("Your mail app can’t take the file from Portnaut. Drag “\(report.fileName)” from the Finder window into the email.").font(.system(size: 13)).fixedSize(horizontal: false, vertical: true) }
        Text(reopened ? "If you sent this email \(when(report.date)), you’re done: one is enough." : "Send it once and you’re done: one email is enough.")
            .font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
        small("\(Publisher.name) reads every report and replies to the address you send it from.")
        VStack(alignment: .leading, spacing: 10) {
            Text("No email opened, or you use mail in a browser?").font(.system(size: 12, weight: .semibold))
            small("Write to \(Publisher.supportEmail) and attach “\(report.fileName)” from your Downloads folder.")
            HStack {
                copyButton("Copy Address", Publisher.supportEmail)
                copyButton("Copy Message", report.note)
                Button("Show Report") { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: report.path)]) }
            }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Palette.card, in: RoundedRectangle(cornerRadius: 10))
        HStack {
            Button(reopened ? "Open Email" : "Open Email Again") { state.attached = model.writeReportEmail(report) }
            Spacer()
            if reopened { Button("Back") { state.made = nil } }
            Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
        }
    }

    private func copyButton(_ title: String, _ text: String) -> some View {
        Button(state.copied == title ? "Copied" : title) {
            NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text, forType: .string)
            state.copied = title
        }
    }
}
