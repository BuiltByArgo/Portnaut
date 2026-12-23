import Foundation

/// How a Windows program's session ended, read from its lines in session.log.
public struct SessionOutcome: Equatable, Sendable {
    /// The program's file name, such as "Mall3.exe".
    public var program: String
    /// Wine's own line for a crash: "Unhandled page fault on read access to 00000000 at address 0045424B …".
    public var crashLine: String?
    public var exitCode: Int32?
    public var seconds: TimeInterval?
    /// The programs Wine's debugger names as crashed ("(D) C:\Games\game.exe"), by file name.
    /// Empty when the bottle has no crash details yet (set up by an older Portnaut).
    public var crashedPrograms: [String] = []
    /// From the program's start to the session's last timestamped line, when the slice has both.
    public var sessionSeconds: TimeInterval?
    public var crashed: Bool { crashLine != nil }

    /// Whether to offer a report. In a program's own session any crash counts, a game's helper or
    /// pre-launcher included. In a launcher's session (`launcherSession`) a crash counts only when
    /// Wine's debugger names one of `expected` (the launcher, and the game it starts), not a helper
    /// such as its web view, and the first process's exit code says nothing (Steam restarts itself
    /// with code 42). An error exit counts only within half a minute: a program the person closes
    /// after a while exits however it likes.
    /// A crash Wine's debugger doesn't name (a program that ends itself with a fast fail, such as
    /// Ubisoft Connect's c0000409) counts in a launcher's session only when the whole session ended
    /// within a minute: then the launcher itself went down, not a helper.
    public func isProblem(expected: [String], launcherSession: Bool) -> Bool {
        if crashed {
            guard launcherSession else { return true }
            if crashedPrograms.isEmpty { return (sessionSeconds ?? .infinity) < 60 }
            return crashedPrograms.contains { crashed in expected.contains { $0.caseInsensitiveCompare(crashed) == .orderedSame } }
        }
        guard !launcherSession, let exitCode, exitCode != 0 else { return false }
        return (seconds ?? .infinity) < 30
    }
    /// For a program started directly: `isProblem(expected: [program], launcherSession: false)`.
    public var isProblem: Bool { isProblem(expected: [program], launcherSession: false) }

    /// "Mall Tycoon 3 crashed 7 seconds after it started." for the alert Portnaut shows.
    public func headline(name: String) -> String {
        crashed ? "\(name) crashed" : "\(name) closed with an error"
    }
    public func explanation(name: String) -> String {
        let when = seconds.map { " \($0 < 120 ? Diagnostics.formatted($0) : "\(Int($0 / 60)) minutes") after it started" } ?? ""
        if crashed { return "\(name) stopped working\(when)." }
        return "\(name) closed\(when), with error code \(exitCode.map(String.init) ?? "?")."
    }
}

/// Everything about a problem report that does not need AppKit: reading sessions, removing
/// personal details, and putting the parts together. Portnaut writes the file and opens the email.
public enum ProblemReport {
    // MARK: - Sessions

    /// What happened to the first program started in a slice of session.log: ProcessRunner writes
    /// "[time] wine C:\…\Mall3.exe" before it and "[time] exited with code 5 after 7 seconds" after it.
    public static func outcome(of slice: String) -> SessionOutcome? {
        let lines = slice.split(separator: "\n", omittingEmptySubsequences: false)
        guard let start = lines.firstIndex(where: { command(in: $0) != nil }), let program = command(in: lines[start]) else { return nil }
        var outcome = SessionOutcome(program: program)
        let started = timestamp(of: lines[start])
        var last: Date?
        for line in lines[(start + 1)...] {
            if outcome.crashLine == nil, let range = line.range(of: "wine: Unhandled ") ?? line.range(of: "err:seh:NtRaiseException Unhandled ") {
                // "wine: Unhandled page fault …, starting debugger..." or, for a program that ends itself
                // without Wine's debugger, "err:seh:NtRaiseException Unhandled exception code c0000409 …".
                outcome.crashLine = String(line[range.upperBound...]).replacingOccurrences(of: ", starting debugger...", with: "")
            }
            if let time = timestamp(of: line) { last = time }
            if outcome.exitCode == nil, let exit = exit(in: line) {
                outcome.exitCode = exit.code
                outcome.seconds = exit.seconds
            }
            if let crashed = debuggee(in: line), !outcome.crashedPrograms.contains(crashed) { outcome.crashedPrograms.append(crashed) }
        }
        if let started, let last { outcome.sessionSeconds = last.timeIntervalSince(started) }
        return outcome
    }

    /// The time ProcessRunner put at the start of its lines: "[2026-12-08T22:10:49Z] …".
    static func timestamp(of line: Substring) -> Date? {
        guard line.hasPrefix("["), let close = line.firstIndex(of: "]") else { return nil }
        return ISO8601DateFormatter().date(from: String(line[line.index(after: line.startIndex)..<close]))
    }

    /// The crashed program in a line of Wine's debugger's thread list: "000000d4 (D) C:\crashme.exe".
    static func debuggee(in line: Substring) -> String? {
        let parts = line.split(separator: " ", maxSplits: 2)
        guard parts.count == 3, parts[0].count == 8, parts[0].allSatisfy(\.isHexDigit), parts[1] == "(D)" else { return nil }
        return parts[2].split(whereSeparator: { $0 == "\\" || $0 == "/" }).last.map(String.init)
    }

    /// The Windows program in a "[time] wine <program> <arguments>" line; nil for other lines,
    /// such as wineserver's.
    static func command(in line: Substring) -> String? {
        guard line.hasPrefix("["), let close = line.firstIndex(of: "]") else { return nil }
        let rest = line[line.index(after: close)...].drop { $0 == " " }
        guard rest.hasPrefix("wine ") else { return nil }
        var arguments = rest.dropFirst("wine ".count)
        // msiexec /i H:\Setup.msi: the package is what the person started.
        if arguments.hasPrefix("msiexec ") { arguments = arguments.split(separator: " ").last ?? arguments }
        // A path may hold spaces ("C:\Program Files\…\Edge.exe"): the program ends at its ".exe".
        let text = String(arguments)
        let end = text.range(of: ".exe", options: [.caseInsensitive])?.upperBound ?? text.range(of: ".msi", options: [.caseInsensitive])?.upperBound
        let path = end.map { String(text[..<$0]) } ?? String(text.split(separator: " ").first ?? "")
        let name = path.split(whereSeparator: { $0 == "\\" || $0 == "/" }).last.map(String.init) ?? path
        return name.isEmpty ? nil : name
    }

    static func exit(in line: Substring) -> (code: Int32, seconds: TimeInterval)? {
        guard let range = line.range(of: "] exited with code ") else { return nil }
        let parts = line[range.upperBound...].split(separator: " ")
        guard let code = parts.first.flatMap({ Int32($0) }) else { return nil }
        // "… after 7 seconds" / "… after 1 second"
        let seconds = parts.count >= 3 && parts[1] == "after" ? TimeInterval(parts[2]) : nil
        return (code, seconds ?? 0)
    }

    // MARK: - Wine's crash details

    /// Wine's debugger writes a crash's details to this file in the bottle (C:\Portnaut\crash.log),
    /// set up by the bottle's profile; Portnaut moves them into session.log when the session ends.
    public static let crashFile = "Portnaut/crash.log"

    /// The registry part that sends crash details to `crashFile` instead of Wine's crash dialog.
    /// The dialog's details would otherwise be lost: with the dialog off, Wine's debugger writes to
    /// a console nobody sees, so cmd redirects it (tested with a program that reads address 0).
    public static let crashRegistry: String = {
        func debugger(_ system: String) -> String {
            "\"C:\\\\windows\\\\\(system)\\\\cmd.exe /c C:\\\\windows\\\\\(system)\\\\winedbg.exe --auto %ld %ld >> C:\\\\Portnaut\\\\crash.log 2>&1\""
        }
        return """
        [HKEY_CURRENT_USER\\Software\\Wine\\WineDbg]
        "ShowCrashDialog"=dword:00000000

        [HKEY_LOCAL_MACHINE\\Software\\Microsoft\\Windows NT\\CurrentVersion\\AeDebug]
        "Auto"="1"
        "Debugger"=\(debugger("system32"))

        [HKEY_LOCAL_MACHINE\\Software\\Wow6432Node\\Microsoft\\Windows NT\\CurrentVersion\\AeDebug]
        "Auto"="1"
        "Debugger"=\(debugger("syswow64"))


        """
    }()

    /// The useful part of Wine's crash details: the error, registers and backtrace, the Windows
    /// modules and threads. The macOS libraries Wine also lists, over a thousand lines, are left out.
    public static func trimmedCrashDetails(_ text: String) -> String {
        text.replacingOccurrences(of: "\r", with: "")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.hasPrefix("Mach-O") }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Sizes

    /// A log without MoltenVK's extension lists, and at most its last `maxBytes`, starting at a line.
    public static func capped(_ log: String, maxBytes: Int) -> String {
        let clean = log.split(separator: "\n", omittingEmptySubsequences: false).filter { !Diagnostics.isNoise($0) }.joined(separator: "\n")
        let data = Data(clean.utf8)
        guard data.count > maxBytes else { return clean }
        var tail = String(decoding: data.suffix(maxBytes), as: UTF8.self)
        if let newline = tail.firstIndex(of: "\n") { tail = String(tail[tail.index(after: newline)...]) }
        return "[Earlier lines left out: the whole log is \(ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file)).]\n" + tail
    }

    // MARK: - Personal details

    /// Removes what could identify the person: the home folder, their user name in Windows paths
    /// (Wine names the bottle's user folder after the Mac's), their full name, the Mac's name,
    /// email addresses, and the values of passwords, tokens and account ids. `secrets` false leaves
    /// out the last part, for text Portnaut writes itself: a game called "Quill’s Last Ticket" would
    /// otherwise lose the word after "Ticket:" in the bottle listing.
    public static func redact(_ text: String, home: String, userName: String, fullName: String = "", hostName: String = "", secrets: Bool = true) -> String {
        var result = text
        if !home.isEmpty { result = result.replacingOccurrences(of: home, with: "~") }
        func replace(_ pattern: String, _ template: String) {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
            result = regex.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: template)
        }
        if !userName.isEmpty {
            let user = NSRegularExpression.escapedPattern(for: userName)
            // C:\users\niels, /Users/niels, users/niels (Wine's drive_c folder), any case.
            replace("(?im)([\\\\/]users[\\\\/]+)\(user)(?=[\\\\/\"'\\s:;,)]|$)", "$1[user]")
        }
        // Wine and launchers also print the Windows user name on its own ("User: sam" in a real Epic log),
        // unless it is a common word that would take out other text.
        if userName.count >= 3, !["user", "admin", "guest", "test", "mac", "game", "games", "steam", "wine", "home", "player"].contains(userName.lowercased()) {
            replace("(?i)\\b\(NSRegularExpression.escapedPattern(for: userName))\\b", "[user]")
        }
        for name in [fullName, hostName] where name.count >= 3 {
            replace("(?i)\\b\(NSRegularExpression.escapedPattern(for: name))\\b", "[name]")
        }
        replace("[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}", "[email]")
        guard secrets else { return result }
        // Account ids written as ids: Ubisoft Connect logs "User: 8d0c2c2b-…" and "/v1/profiles/8d0c2c2b-…".
        // Other ids (a game's space id) stay: they say which game it was.
        replace("(?i)((?:(?<![a-z])user|userid|user_id|profileid|profile_id|/profiles/)[\"']?\\s*[=:]?\\s*[\"']?)[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", "$1[removed]")
        replace("(?i)\\b(bearer|basic)\\s+[A-Za-z0-9._~+/=-]+", "$1 [removed]")
        // A whole key followed by = or : ("access_token=…", "DisplayName: …"), not a name that merely
        // ends in one, such as Epic's "AcquireDedicatedRefreshToken: Requesting …".
        replace("(?i)(?<![a-z])(loginid|login_id|refreshtoken|refresh_token|token|password|passwd|authorization|sessionid|session_id|ticket|secret|cookie|exchangecode|exchange_code|accountid|account_id|account id|displayname|display_name|display name)([\"']?\\s*[=:]\\s*[\"']?)([^\\s,;\"']+)", "$1$2[removed]")
        return result
    }

    // MARK: - The report

    public struct Part: Sendable {
        public var title: String
        public var content: String
        /// Written by Portnaut, not by Windows programs: no passwords or tokens to look for.
        public var fromPortnaut: Bool
        public init(_ title: String, _ content: String, fromPortnaut: Bool = false) {
            self.title = title; self.content = content; self.fromPortnaut = fromPortnaut
        }
    }

    /// The report's text: a short summary first, then each part under its own heading.
    /// `redact`, when given, runs over the summary and each part; its Bool says whether to look for secrets.
    public static func text(summary: String, parts: [Part], redact: ((String, Bool) -> String)? = nil) -> String {
        let clean = redact ?? { text, _ in text }
        var text = clean(summary.trimmingCharacters(in: .newlines), false) + "\n"
        for part in parts where !part.content.isEmpty {
            text += "\n\n===== \(clean(part.title, false)) =====\n\n" + clean(part.content.trimmingCharacters(in: .newlines), !part.fromPortnaut) + "\n"
        }
        return text
    }

    /// The file name in Downloads: "Portnaut report 2026-12-04 1932.txt".
    public static func fileName(date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HHmm"
        return "Portnaut report \(formatter.string(from: date)).txt"
    }

    /// The email's subject. Its text is only what the person typed: a template with questions, and
    /// later one line about the file, were in the way of that.
    public static func mailSubject(version: String, program: String?) -> String {
        "Portnaut \(version) problem" + (program.map { ": \($0)" } ?? "")
    }
}

/// The last report Portnaut made, so it can say so instead of making another for the same problem.
public struct MadeReport: Codable, Equatable, Sendable {
    /// Where the report was saved.
    public var path: String
    public var date: Date
    /// The program or game it was about, when Portnaut knew.
    public var program: String?
    /// What the person wrote, which is the whole email.
    public var note: String
    /// Portnaut's version when it was made.
    public var version: String
    public init(path: String, date: Date, program: String?, note: String, version: String) {
        self.path = path; self.date = date; self.program = program; self.note = note; self.version = version
    }
    public var fileName: String { (path as NSString).lastPathComponent }
    /// Within two days a new report is likely about the same problem.
    public func isRecent(at now: Date = Date()) -> Bool { (0..<2 * 86400).contains(now.timeIntervalSince(date)) }
}

/// The Mac's model, chip and memory, for the top of a report.
public struct MacDetails: Sendable {
    public var model: String
    public var chip: String
    public var memory: String
    public static func current() -> MacDetails {
        func string(_ name: String) -> String {
            var size = 0
            guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return "?" }
            var buffer = [CChar](repeating: 0, count: size)
            guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return "?" }
            return String(cString: buffer)
        }
        let bytes = Int64(ProcessInfo.processInfo.physicalMemory)
        return MacDetails(model: string("hw.model"), chip: string("machdep.cpu.brand_string"),
                          memory: "\(bytes / 1_073_741_824) GB")
    }
    public var summary: String { "\(chip), \(memory) memory (\(model))" }
}
