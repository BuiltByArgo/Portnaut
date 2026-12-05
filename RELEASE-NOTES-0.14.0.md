# Portnaut 0.14.0

**When a game crashes, Portnaut now says so, and helps you report it.**

Portnaut runs Windows games on Apple silicon Macs. Free and open source, by Built by Argo. Public beta.

## What's new

- **Report a Problem.** In the **Help** menu, on the **Diagnostics** page, and in Portnaut's error messages. Portnaut saves a report to your **Downloads** folder and tells you where to send it: **Write Email** starts a message to us (Apple Mail attaches the report for you), or attach it in the mail you use. Nothing is sent unless you send it.
- **Crashes are noticed.** When a game crashes, or closes with an error within half a minute of starting, Portnaut says so, for example "Mall Tycoon 3 crashed", with a button to report it, instead of "exited with code 5". It stays quiet when a launcher restarts itself, when one of its helpers crashes, or when you stopped the game yourself.
- **Crash details in the log.** Wine's crash dialog is replaced by Portnaut's message, and Wine's crash details (which part of the game crashed, and where) now go into the log, where they help find the cause. Your bottles get this the next time you start something in them.
- **Fuller reports.** A report now holds the whole logs rather than their last lines, your Mac's model, chip and memory, each bottle's settings and components, the session that went wrong, and, in Epic Games bottles, the Epic Games Launcher's own log. **Save Report…** (formerly Export Diagnostics…) saves the same report wherever you like.

## Tested so far

On an M4 Pro with macOS 27.2.1, with a small test program that crashes the way a real game in a player's report did: the crash details reached the log, Portnaut showed its message, and the report came out complete, with nothing personal in it. Reporting from Apple Mail was tried too. Real game crashes, and macOS 26, are still to come: please report what you find.

## Update

- **Have 0.13.0 or later?** Click **Check for Updates** in Portnaut's sidebar and choose **Install Update**.
- **Have 0.12.0 or earlier?** Download `Portnaut-0.14.0.zip` below, open it, and move **Portnaut** to your Applications folder, choosing **Replace**: your bottles, games and saves stay. Portnaut isn't notarized by Apple yet, so the first time, allow it in **System Settings › Privacy & Security** with **Open Anyway**.

## Check your download

```
shasum -a 256 Portnaut-0.14.0.zip
94c6f18cbf4493aceba8592ca086db3ed47ab7c8596934ae72f5eb60704c39ef
```

## Privacy

Still no account, analytics or tracking. A report stays on your Mac until you send it yourself. Before saving it, Portnaut removes your name and user name, your Mac's name, email addresses, and passwords, tokens and account ids; it's a plain text file you can read first.

Support: [builtbyargo@proton.me](mailto:builtbyargo@proton.me) · Support Portnaut on [Ko-fi](https://ko-fi.com/A2H229BWWV)
