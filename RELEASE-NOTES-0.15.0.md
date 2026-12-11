# Portnaut 0.15.0

**Setting up Portnaut works again, and Portnaut notices more kinds of crashes.**

Portnaut runs Windows games on Apple silicon Macs. Free and open source, by Built by Argo. Public beta.

## What's fixed

- **Prepare Portnaut works again.** Since about 10 December, setting up Portnaut for the first time stopped with "The download server returned an error", on any connection. One of the three packages Prepare downloads, the Sikarugir project's template 1.0.11 (D3DMetal, DXVK and support libraries), was removed from its old download page. Portnaut now downloads Highball's copy of the exact same file, checked against the same checksum. If you already use Portnaut, nothing changes for you.
- **Clearer download errors.** When a download fails, Portnaut now names the file and what the server answered, so a moved file can be told apart from a connection problem.

## What's new

- **More crashes noticed.** Some programs end themselves when something goes wrong, without the usual crash. Ubisoft Connect did this in a player's report, taking the game with it, and Portnaut said nothing. Portnaut now notices these too, and offers **Report a Problem**.
- **Ubisoft Connect's logs in reports.** A report from a Ubisoft Connect bottle now includes Ubisoft Connect's own logs, with your Ubisoft account id left out.
- **Reports say what Portnaut showed you.** Every message Portnaut shows also goes into its log, and a report lists the messages since Portnaut opened. A report sent when setting up fails now says why. Reports also say whether Rosetta is installed.

## Tested so far

On an M4 Pro with macOS 27.2.1: setting up Portnaut from scratch downloads and verifies all three packages and finishes. The new crash checks were run over real logs from players' reports: they speak up for the crashes in those logs and stay quiet for sessions that ran fine. Ubisoft Connect's log was checked for leftover account ids on a real one.

## Update

- **Have 0.13.0 or later?** Click **Check for Updates** in Portnaut's sidebar and choose **Install Update**.
- **New to Portnaut, or have 0.12.0 or earlier?** Download `Portnaut-0.15.0.zip` below, open it, and move **Portnaut** to your Applications folder (choosing **Replace** if you had it): your bottles, games and saves stay. Portnaut isn't notarized by Apple yet, so the first time, allow it in **System Settings › Privacy & Security** with **Open Anyway**.

## Check your download

```
shasum -a 256 Portnaut-0.15.0.zip
8bad9f5505940e2cd1708acc0aed6632801c145360e03c8d32146d8f1043bd39
```

## Privacy

Still no account, analytics or tracking. Reports stay on your Mac until you send one yourself; they leave out your name, email addresses, passwords, tokens and account ids, Ubisoft's included.

Support: [builtbyargo@proton.me](mailto:builtbyargo@proton.me) · Support Portnaut on [Ko-fi](https://ko-fi.com/A2H229BWWV)
