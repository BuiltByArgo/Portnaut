# Portnaut 0.15.2

**Ubisoft Connect shows its window when a game opens it, restoring a snapshot is safer, and reporting a problem is one short window.**

Portnaut runs Windows games on Apple silicon Macs. Free and open source, by Built by Argo. Public beta.

## What's fixed

- **Ubisoft Connect opened as a see-through window.** A Ubisoft game bought on Steam or Epic opens Ubisoft Connect itself, and its window stayed completely transparent on DXMT and D3DMetal, so you couldn't sign in. Every bottle now gives Connect the settings its window needs, whoever opens it. Bottles you already have get them the next time you start something in them. Keep using DXMT or D3DMetal for Ubisoft games: Ubisoft blocks sign-in on DXVK.
- **Some Windows programs closed as soon as they opened.** Programs made with Microsoft's WPF, which many game launchers and tools use, couldn't read the Mac's fonts and stopped at their first line of text. They can now read the fonts that come with macOS. A program that asks for a font you installed yourself can still close.
- **Restoring your oldest automatic snapshot could break the bottle.** With three automatic snapshots in a bottle, restoring the oldest one deleted it halfway and left the bottle without its Windows folder. Portnaut now copies the snapshot first and only then swaps it in, so if a restore fails, your bottle stays as it was. If this happened to you: restore the newest snapshot called **Before restoring …** in that bottle.
- **No restoring while a program is still running.** If a Windows program in the bottle won't close, Portnaut now stops there and tells you, instead of replacing its files underneath it.
- **A failed new bottle leaves other folders alone.** If making a bottle failed, Portnaut could remove a folder with the same name that was already there.
- **Removing a game clears its settings.** Its Windows version and DLL settings no longer stay behind in the bottle, where another game with the same file name would pick them up.

The last four come from pull requests by Roman Frołow. Thank you!

## What's new

- **Report a Problem is one window.** Say what happened, press **Write Email**, and send it. The email holds only your own words and the report. Apple Mail attaches the report for you; with another mail app, Portnaut shows you the file to drag in. If you made a report in the last two days, the window shows you that one first.
- **Reports include Ubisoft Connect's own logs** from any bottle that has it, not only Ubisoft Connect bottles.

## Tested so far

On an M4 Pro with macOS 27.3, in a separate copy of Portnaut with its own test bottles:

- A program that opens Ubisoft Connect the way a game does: in the same bottle, a see-through window with 0.15.1's settings and Ubisoft's sign-in page with these.
- A small WPF program that closed at once in the old version opens and shows its text.
- Restoring the oldest of three automatic snapshots brought the bottle back whole, and it still started Windows programs.

Not tested yet: signing in to Ubisoft Connect when a game opened it, a real Ubisoft game from Steam or Epic, and mail apps other than Apple Mail. If you try one, we'd like to hear how it went.

## Update

- **Have 0.13.0 or later?** Click **Check for Updates** in Portnaut's sidebar and choose **Install Update**.
- **New to Portnaut, or have 0.12.0 or earlier?** Download `Portnaut-0.15.2.zip` below, open it, and move **Portnaut** to your Applications folder (choosing **Replace** if you had it): your bottles, games and saves stay. Portnaut isn't notarized by Apple yet, so the first time, allow it in **System Settings › Privacy & Security** with **Open Anyway**.

## Check your download

```
shasum -a 256 Portnaut-0.15.2.zip
dd8bc70ee10892f97d4701cd8abdc0e4b3b128127c88c516e4dbdd63ca1eca91
```

## Privacy

Still no account, analytics or tracking. Reports stay on your Mac until you send one yourself; they leave out your name, email addresses, passwords, tokens and account ids. What you type in Report a Problem goes into the report without your name and email addresses, and into the email as you wrote it.

Support: [builtbyargo@proton.me](mailto:builtbyargo@proton.me) · Support Portnaut on [Ko-fi](https://ko-fi.com/A2H229BWWV)
