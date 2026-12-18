# Portnaut 0.15.1

**Visual C++ installs no longer look like failures, Steam games can start on their own, and reports ask what you were doing.**

Portnaut runs Windows games on Apple silicon Macs. Free and open source, by Built by Argo. Public beta.

## What's fixed

- **Visual C++ said it failed when it hadn't.** If a bottle already had a newer Visual C++, installing it from **Windows components** stopped with "exited with code 102". Nothing was wrong: that is Microsoft's "a newer version is already installed", cut short on its way from Windows to the Mac. Portnaut now understands it, and the same for installers that only want a restart.
- **Reports keep ordinary words.** Portnaut leaves passwords and tokens out of reports, but it was too strict with its own text: a game with "Ticket" in its name lost part of its folder path. Passwords and tokens are still removed from the logs of Windows programs, and your name and email addresses from everything.

## What's new

- **Start a Steam game without going through Steam.** Some Unreal Engine games stop with a message that they need Visual C++, even when it's installed. That check sits in a small program Steam starts before the game. In the game's settings, turn on **Start the game itself, not through Steam**. Most games still need Steam open: start Steam first, then press **Play**, and the game starts beside it. It works for games from other launchers that Portnaut starts through their launcher, too.
- **Report a Problem asks what you were doing.** Type a line and it goes into the report and the email. Reports also say which game you started last, and how.

## Tested so far

On an M4 Pro with macOS 27.3, in a separate copy of Portnaut with its own test bottle: Wine passes the installer codes on exactly as Portnaut now expects, and a real failure still counts as one. A stand-in for a Steam game started on its own, and beside another program already running in the bottle, with its Steam app id set. A test program made to crash brought up the alert, the new question and a report with the typed line in it.

Not tested yet: a real Unreal Engine game from Steam with the new setting. If you try one, we'd like to hear how it went.

## Update

- **Have 0.13.0 or later?** Click **Check for Updates** in Portnaut's sidebar and choose **Install Update**.
- **New to Portnaut, or have 0.12.0 or earlier?** Download `Portnaut-0.15.1.zip` below, open it, and move **Portnaut** to your Applications folder (choosing **Replace** if you had it): your bottles, games and saves stay. Portnaut isn't notarized by Apple yet, so the first time, allow it in **System Settings › Privacy & Security** with **Open Anyway**.

## Check your download

```
shasum -a 256 Portnaut-0.15.1.zip
aa3445d91e78e85edd7030454d7d0cc0d3df92acecf4bdccbcaa7ee7416b2a79
```

## Privacy

Still no account, analytics or tracking. Reports stay on your Mac until you send one yourself; they leave out your name, email addresses, passwords, tokens and account ids. What you type in Report a Problem goes into the report as you wrote it, apart from your name and email addresses.

Support: [builtbyargo@proton.me](mailto:builtbyargo@proton.me) · Support Portnaut on [Ko-fi](https://ko-fi.com/A2H229BWWV)
