# Portnaut 0.14.1

**Older games that play music through DirectMusic can have their instruments.**

Portnaut runs Windows games on Apple silicon Macs. Free and open source, by Built by Argo. Public beta.

## What's new

- **General MIDI sound bank.** A new Windows component in each bottle's **Windows components**: Windows' General MIDI instruments (gm.dls), which Wine doesn't include. Older games play their music with it through DirectMusic, and some crash when they start without it. Mall Tycoon 3 did, in a player's report.
- **Offered when it's needed.** If a game crashes right after looking for the sound bank, Portnaut's crash message says so and offers **Accept and Install**. Then start the game again.
- **More crashes noticed.** A crash now counts when a game's own launcher program starts the part that crashes, as many older games do.
- **Epic Games bottles** now say what doesn't work yet: the Epic Games Launcher signs in, but installing games from it fails under Wine with Epic's error DP-06. More in the [Epic Games guide](https://portnaut.com/guides/epic-games-on-mac/).

## Where the sound bank comes from

It's Microsoft's file, from Microsoft's DirectX package of April 2006, as winetricks installs it. Microsoft no longer hosts that package, so Portnaut downloads the Internet Archive's copy of Microsoft's download and checks it against the original's checksum. Like the other Windows components, it's Microsoft software under Microsoft's terms, and Portnaut asks you to accept them first.

## Tested so far

On an M4 Pro with macOS 27.2.1: in a new bottle, DirectMusic couldn't find the sound bank before, and found and opened it after installing, for 64-bit and 32-bit games. A test game that crashed without it got the new message. Mall Tycoon 3 itself is still to be tried with it: reports are very welcome.

## Update

- **Have 0.13.0 or later?** Click **Check for Updates** in Portnaut's sidebar and choose **Install Update**.
- **Have 0.12.0 or earlier?** Download `Portnaut-0.14.1.zip` below, open it, and move **Portnaut** to your Applications folder, choosing **Replace**: your bottles, games and saves stay. Portnaut isn't notarized by Apple yet, so the first time, allow it in **System Settings › Privacy & Security** with **Open Anyway**.

## Check your download

```
shasum -a 256 Portnaut-0.14.1.zip
9ebf1df1081b74f58009c3e287f2cb3907b5b6f2123959d44d25464429d8b1f7
```

## Privacy

Still no account, analytics or tracking. Installing the sound bank downloads it from the Internet Archive (web.archive.org), which sees that the file was asked for; nothing about you or your Mac is sent.

Support: [builtbyargo@proton.me](mailto:builtbyargo@proton.me) · Support Portnaut on [Ko-fi](https://ko-fi.com/A2H229BWWV)
