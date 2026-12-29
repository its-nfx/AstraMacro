# Astra Macro

**0.1.0-dev · Windows · AutoHotkey v2**

Astra Macro is an independent fork of [Natro Macro](https://github.com/NatroTeam/NatroMacro) for Bee Swarm Simulator. It builds on Natro 1.1.2 and keeps the original AutoHotkey patterns, routes and INI settings. This development build has not completed in-game testing.

A Windows app built with C# and Avalonia is planned. The current build still uses AutoHotkey. There is no .NET setup step yet.

## Getting started

1. Download the [Astra Macro source ZIP](https://github.com/its-nfx/AstraMacro/archive/refs/heads/main.zip) or clone this repository. The main branch changes over time.
2. Extract the entire folder to a writable location. Keep both bundled AutoHotkey executables in `submacros`.
3. Close any running copy of the macro. Open `START.bat` from the extracted folder.
4. Review the field, pattern and hotkeys before starting. Keep the Roblox window visible.

| Default key | Action |
| --- | --- |
| F1 | Start |
| F2 | Pause or resume |
| F3 | Stop and reload |

## Beesmas

Open **Collect/Kill → Collect** and select a mode beside Beesmas. **Auto** reads [the Astra flag](data/beesmas.txt) from GitHub and falls back to the bundled copy if the request fails. **On** and **Off** override the flag. **Timed** enables the event for 1–90 days before returning to Auto.

## Moving from an older installation

Keep a backup of your previous installation. Run Astra in a separate folder and close it before copying settings. Only import patterns and routes you trust. They can execute AutoHotkey code. Keep tokens, webhook URLs and private server links out of reports.

Automatic updates are disabled. Install new builds in a fresh folder. The inherited Windows auto-start manager still shares an entry with Natro Macro. Avoid changing it if you use both installations.

## Feedback

[Report a bug](https://github.com/its-nfx/AstraMacro/issues/new?template=bug.yml) or [suggest an improvement](https://github.com/its-nfx/AstraMacro/issues/new?template=suggestion.yml). Include your Astra version and the steps needed to reproduce a problem.

## Credits and license

Original Natro Macro © [Natro Team](https://github.com/NatroTeam). See the [original credits](https://github.com/NatroTeam/.github/blob/main/CREDITS.md) and the Credits tab for developers and testers.

The Astra Macro project modified the original software in December 2026. Changes include independent versioning, GitHub support links, offline credits and manual Beesmas controls. Astra Macro is distributed under the [GNU GPL version 3](LICENSE.md) or later, without warranty. Bundled third-party components retain their own notices, including [Gdip_ImageSearch by MasterFocus, ported by SP](lib/Gdip_ImageSearch.ahk) under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
