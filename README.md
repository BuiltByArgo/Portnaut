<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="Portnaut icon: a game controller drawn as a ringed planet">
</p>

<h1 align="center">Portnaut</h1>

<p align="center">
  <strong>Play Windows games on your Mac. Free.</strong><br>
  An open-source app for Apple silicon, made by Built by Argo.
</p>

<p align="center">
  <img alt="Version 0.15.2" src="https://img.shields.io/badge/version-0.15.2-FF8A3D">
  <img alt="macOS 14.6 or later" src="https://img.shields.io/badge/macOS-14.6%2B-141B3A">
  <img alt="Apple silicon" src="https://img.shields.io/badge/Apple%20silicon-M1%20or%20later-141B3A">
  <img alt="Free, MIT licence" src="https://img.shields.io/badge/licence-MIT-141B3A">
</p>

<p align="center">
  <a href="https://github.com/BuiltByArgo/Portnaut/releases/latest"><img alt="Download Portnaut 0.15.2" src="https://img.shields.io/badge/Download%20Portnaut-0.15.2-FF8A3D?style=for-the-badge"></a>
  <a href="https://ko-fi.com/A2H229BWWV"><img alt="Support Portnaut on Ko-fi" src="https://img.shields.io/badge/Support%20Portnaut-Ko--fi-72A4F2?style=for-the-badge&logo=kofi&logoColor=white"></a>
  <a href="https://portnaut.com"><img alt="Portnaut's website" src="https://img.shields.io/badge/Website-portnaut.com-141B3A?style=for-the-badge"></a>
</p>

<p align="center">
  <img src="docs/screenshots/library.png" width="880" alt="Portnaut's library, with a sample game ready to play">
</p>

Portnaut keeps each game launcher or game in its own **bottle**, a separate Windows environment, and
runs it with Wine and a graphics translator that turns Direct3D into Apple's Metal. It looks at every
game you add and recommends the translator that suits it. In easy mode it sets each game up for you:
install a game and play. Public beta.

## Features

### A bottle for every launcher

Steam, the EA app, Ubisoft Connect, the Epic Games Launcher, Battle.net, the Rockstar Games
Launcher, GOG Galaxy and Amazon Games install in a few clicks, from their publishers' own installers,
or run any Windows installer you choose. The Epic Games Launcher opens, but
[can't install games under Wine yet](https://portnaut.com/guides/epic-games-on-mac/). Each bottle picks
its renderer: **DXMT**, **D3DMetal**, **DXVK** or Wine's own. Portnaut tells you which one a game should
use and why.

<p align="center">
  <img src="docs/screenshots/bottles.png" width="880" alt="A bottle's settings: renderer choice with a recommendation, MetalFX and DLSS">
</p>

### Easy mode: install a game and play

New bottles start in easy mode. When you press Play, Portnaut switches the bottle to the renderer that
suits the game (the one measured fastest on your Mac, else the one it was tested on, else the one its
files suggest) and backs up your saves first. Advanced settings stay one click away.

### Will It Run?

Check a game before you buy or download it: about 13,000 games with Mac reports, anti-cheat and Linux
players' results, from Highball's open compatibility database. Every game in your library shows its
verdict, and Portnaut warns you when Steam starts downloading a game that can't run, before the
download finishes. Found a game? **Set Up** asks where you have it, then makes that store's bottle
and installs the store for you. The check happens on your Mac; nothing about what you search is sent
anywhere.

### Find My Best Setup

Portnaut plays a game once on each renderer it can use, measures every round on your Mac, and keeps
the fastest. Easy mode then starts the game there.

### Couch Mode

Your library, full screen on a TV, driven by a controller: choose with the D-pad, A to play, B to
leave. Portnaut comes back to the front when the game closes.

### Settings for each game

Per game: launch arguments, the Windows version the game sees, DLL overrides for mods, and
environment variables. A Steam game that won't start through Steam can start on its own instead.

<p align="center">
  <img src="docs/screenshots/game-settings.png" width="880" alt="A game's settings: name, launch arguments, Windows version, DLL overrides and environment variables">
</p>

### Snapshots and save backups

Portnaut snapshots a whole bottle before every risky change, so it can always go back. It can also
back up your game saves to your Documents folder before every game, keeping the ten newest copies.

<p align="center">
  <img src="docs/screenshots/snapshots.png" width="880" alt="A bottle's snapshots and save backups">
</p>

### Updates, inside the app

Portnaut updates itself: **Check for Updates** in the sidebar finds a new release here and installs it
in one click, or Portnaut can check once a day if you allow it. Updates are signed by Built by Argo and
checked before they install, and an update waits until your games have closed. Wine and the renderers
update from inside the app too, with a snapshot first and a way back.

<p align="center">
  <img src="docs/screenshots/component-updates.png" width="880" alt="Component Updates: installed and available versions of Wine, DXMT, D3DMetal, DXVK and MoltenVK">
</p>

### And also

- **Games appear by themselves:** Steam games join the library as they install. Portnaut looks for games
  from the EA app, GOG and Amazon Games too, but we haven't tried that with real games yet.
  **Find Programs** lists anything else, such as Battle.net and most Ubisoft games.
- **Controllers:** recognised through SDL (Xbox, PlayStation, Switch and most others) and shown to
  games as Xbox controllers, with a test panel.
- **Windows components:** Visual C++ runtimes, .NET Desktop Runtime 8, the DirectX 9–11 helper
  libraries, and the General MIDI sound bank that older games play their music with.
- **Performance records:** frame rate, lows and GPU time for every session, to compare renderers.
- **Settings** (⌘,): the Windows version new bottles start with, performance recording for every bottle, and cover art.
- **Cover art** for Steam games in the library and Couch Mode, from the copies Steam keeps on your Mac.
- **Voice chat:** games can use your microphone once you allow Portnaut in macOS's question.
- **Report a Problem:** when a game crashes Portnaut says so, keeps Wine's crash details in the log, asks what happened, and opens an email with your words and a report, with your name, email addresses and passwords left out of the report.
- **Experimental:** MetalFX upscaling, and DLSS through MetalFX for games that offer DLSS.

Tested most with Assassin's Creed III Remastered through Ubisoft Connect: missions played at about
60 fps on an M4 Pro in October 2026. We've tested most other launchers only up to their sign-in page,
and the EA app up to its installer's agreement screen.

## Get started

**You need:**
- a Mac with Apple silicon (M1 or later)
- macOS 14.6 or later
- about 3 GB of free space, plus room for your games
- **Rosetta.** Portnaut tells you if it's missing; to install it, open Terminal and run
  `softwareupdate --install-rosetta`.

1. **Download** `Portnaut-<version>.zip` from the
   [latest release](https://github.com/BuiltByArgo/Portnaut/releases/latest), open it, and move
   **Portnaut** to your Applications folder.
2. **Open Portnaut.** It isn't notarized by Apple yet, so macOS stops it the first time:
   1. Open **System Settings › Privacy & Security**.
   2. Scroll to the message about Portnaut and choose **Open Anyway**, then confirm.

   After that it opens normally.
3. **Choose Prepare Portnaut.** It downloads Wine and the renderers once (a few hundred MB), checks
   them, and sets them up in `~/Library/Application Support/Portnaut`.
4. **Bottles › New Bottle…**: pick a launcher or an empty bottle. Install the launcher, sign in, and
   install a game.

Step-by-step [guides](https://portnaut.com/guides/) for Steam, Ubisoft Connect, the EA app, Epic Games,
Battle.net and GOG, and for games such as GTA 5 and Red Dead Redemption 2, are on
**[portnaut.com](https://portnaut.com)**, with a comparison of the renderers and
[answers to common questions](https://portnaut.com/faq/).

To check a download, compare `shasum -a 256 Portnaut-<version>.zip` in Terminal with the checksum on
the release page.

## What Portnaut downloads

Portnaut itself contains only its own code. When you ask it to, it downloads:

| What | From | Licence |
| --- | --- | --- |
| Wine 11, DXMT and MoltenVK | Highball's public releases on GitHub (Wine built from the sources CodeWeavers publishes) | LGPL, Apache-2.0 |
| D3DMetal, DXVK, GStreamer, SDL and support libraries | The Sikarugir project's template 1.0.11, from Highball's unmodified copy on GitHub | Apple's Game Porting Toolkit licence for D3DMetal; open-source licences for the rest |
| Game launchers (Steam, the EA app, Ubisoft Connect, the Epic Games Launcher, Battle.net, the Rockstar Games Launcher, GOG Galaxy, Amazon Games) | Their publishers: Valve, Electronic Arts, Ubisoft, Epic Games, Blizzard, Rockstar Games, GOG and Amazon | Their own terms, which their installers show |
| Visual C++, .NET and DirectX components | Microsoft | Microsoft's terms; Portnaut asks you to accept them first |
| General MIDI sound bank (gm.dls) | Microsoft's DirectX package of April 2006, which Microsoft no longer hosts: the Internet Archive's copy of Microsoft's download, checked against the original | Microsoft's terms; Portnaut asks you to accept them first |
| The compatibility list behind Will It Run? (a copy ships in the app) | Highball's public database: [highball-db](https://github.com/gauthierpiarrette/highball-db) | CC0; predictions from ProtonDB's Linux reports under the ODbL; the anti-cheat list from Are We Anti-Cheat Yet? under MIT |

Every runtime download is checked against a published SHA-256 checksum before it's installed. Full
details are in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

D3DMetal is Apple's, from the Game Porting Toolkit. Apple licenses it for non-commercial use in
developing, testing and evaluating games on Apple hardware. Portnaut is free and non-commercial, and
installs it unmodified.

## Privacy

No account, no analytics, no tracking. Portnaut connects to the internet only:
- for the downloads above
- when you open Component Updates, to ask GitHub what's new and to fetch the newest compatibility list
- when you check for Portnaut updates, or once a day if you allow it, to ask this GitHub page whether a
  newer Portnaut exists (nothing about your Mac is sent)
- only if you turn it on in Settings, to download missing cover art for your Steam games from Steam's
  image server

Will It Run? and every game's verdict are worked out on your Mac from that list: Portnaut never sends
what you search for.

Its logs stay on your Mac. A diagnostics report is a file you choose to save and send.

## Good to know

- Games with kernel-level anti-cheat (for example EA Sports FC, Battlefield, Fortnite, Call of Duty
  and GTA Online) don't run under Wine, in Portnaut or anywhere else. Some online games may not allow
  Wine in their terms.
- The Epic Games Launcher can't install games under Wine yet: its installer stops with error DP-06.
  [What works today](https://portnaut.com/guides/epic-games-on-mac/).
- DirectX 12 games need the D3DMetal renderer.
- The Rockstar Games Launcher doesn't start on D3DMetal, so Rockstar bottles use DXMT or DXVK. In Red
  Dead Redemption 2, choose Vulkan in its graphics settings. That game needs a Mac with at least 16 GB
  of memory: [what each Mac did](https://portnaut.com/guides/red-dead-redemption-2-on-mac/#which-mac).
- The windows of Steam, Battle.net, Rockstar's Social Club, GOG Galaxy and Amazon Games are drawn in
  software; games are not.
- Not yet tried by us with real games: Find My Best Setup's rounds, and playing with a controller,
  Couch Mode included. Reports are welcome.
- Portnaut is in public beta: expect rough edges, and keep backups of saves you care about.

## Build from source

**You need:**
- macOS 14.6 or later on Apple silicon
- Apple's Command Line Tools with Swift 6 or later. Xcode isn't needed.

```sh
bash scripts/test.sh     # runs the tests
bash scripts/build.sh    # builds build/Portnaut.app, ad-hoc signed
open build/Portnaut.app
```

`bash scripts/package-release.sh` builds the app and writes `Portnaut-<version>.zip` and its SHA-256
to `release-assets/`; `bash scripts/make-appcast.sh` signs it with the update key and writes
`appcast.xml`, which goes on the release beside the zip. Portnaut's own updates use
[Sparkle](https://sparkle-project.org), which Swift Package Manager fetches when you build. `bash scripts/update-compatibility.sh` refreshes the compatibility list in
`Compatibility/`, which the build copies into the app.

| Folder | What's in it |
| --- | --- |
| `Sources/PortnautCore` | Bottles, Wine, renderers, components, snapshots and updates |
| `Sources/Portnaut` | The SwiftUI app |
| `Sources/PortnautDoctor` | `portnaut-doctor`, a command-line helper the app carries in `Contents/Helpers` |
| `Shims` | A small Metal shim loaded into games |
| `Tests` | The test suite |
| `Icon` | The app icon, drawn into every size by `scripts/make-icon.swift` |
| `Compatibility` | Highball's compatibility list and its licences, shipped in the app |

## Support

Email **[builtbyargo@proton.me](mailto:builtbyargo@proton.me)**, or in Portnaut choose
**Help › Email Built by Argo Support…**. For a problem, choose **Help › Report a Problem…**: Portnaut
asks what happened, saves a report to your Downloads folder and opens an email for you to send. Apple
Mail attaches the report; in another mail app, attach it yourself.

## Licence

Portnaut is free software under the MIT licence, © 2026 Built by Argo ([LICENSE](LICENSE)). This
repository holds its full source code. The components it downloads keep their own licences
([THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)).

<sub>Portnaut is an independent project, not affiliated with or endorsed by Apple, Valve, Electronic
Arts, Ubisoft, Epic Games, Blizzard Entertainment, Rockstar Games, GOG, Amazon, Microsoft, CodeWeavers,
Highball or Sikarugir. Steam, EA, Ubisoft Connect, Epic Games, Battle.net, Rockstar Games, GOG GALAXY,
Amazon Games, Assassin's Creed, Apple, Mac, Metal and MetalFX are trademarks of their owners.</sub>
