# DAORecomp

<a href="https://recomplauncher.com"><picture><source media="(prefers-color-scheme: dark)" srcset="https://recomplauncher.com/assets/press/launcher/badge-light.svg"><img alt="Get it on RecompLauncher" src="https://recomplauncher.com/assets/press/launcher/badge-dark.svg" height="48"></picture></a>

A static re-compilation of **Dragon Age: Origins** (Ultimate Edition) for x64 Windows, x64 / ARM64 Linux and macOS, with Android and iOS builds from the launcher's Cross-Compile tab.

DAORecomp builds a native port of the game on your own computer from your own copy of the game. It is made with the same translator, runtime and launcher as [WhiteRecomp](https://github.com/ps4star/WhiteRecomp) (FINAL FANTASY XIII), [AlbaRecomp](https://github.com/ps4star/AlbaRecomp) (FINAL FANTASY XIII-2) and WeissRecomp (LIGHTNING RETURNS). Every DLL the game uses (Direct3D 9, DirectInput, FMOD, PhysX, SpeedTree, Umbra, Bink, the C runtime, ...) is replaced by hand-written C, so nothing from Windows is needed at run time.

Official Discord: https://discord.gg/FHpmpnBJC

The core translation component (XRC; x86 -> C translator+re-compiler) is open source! It lives at https://github.com/ps4star/XRC

> [!IMPORTANT]
> DAORecomp does **not** contain the game or any copyrighted game data or assets. You need your own copy of Dragon Age: Origins - Ultimate Edition, installed.

> [!NOTE]
> This is an early port. What has been played on the port: the logos and main menu, starting and loading saves, the Dalish Elf origin (exploring, dialogue, the Elven Ruins and its fights), quick save and quick load. Much of the game hasn't been played on it yet, so please report anything that goes wrong (with the game's `DAORecomp.log`, beside it). Known: the party portraits draw their faces dark.

## Download

Get the launcher for your system from the [Releases page](https://github.com/ps4star/DAORecomp/releases):

| System | File |
| --- | --- |
| Windows (64-bit) | `DAORecompLauncher_windows.exe` |
| Linux (x86-64) | `DAORecompLauncher_linux` (run `chmod +x` on it first; needs glibc 2.35 or newer: Ubuntu 22.04, Debian 12, Fedora 36, SteamOS 3 and later) |
| Linux (ARM64) | `DAORecompLauncher_linux_arm64` (run `chmod +x` on it first; glibc 2.35 or newer; it builds the game on the ARM64 computer itself, which needs Clang, Vulkan drivers and SDL2) |
| macOS 10.15 or newer (Intel), macOS 11 or newer (Apple silicon) | `DAORecompLauncher_macos.zip`: unzip it and open `DAORecomp.app`. It isn't signed, so the first time right-click it and choose **Open** (or run `xattr -dr com.apple.quarantine DAORecomp.app`). **Experimental**: see [macOS](#macos). |

Put the launcher in a folder of its own. **Build** creates the game beside it.

The `DAORecomp-vN-windows-x64.zip`, `-linux-x64.tar.gz` and `-linux-arm64.tar.gz` files on the same page are the same launchers packed for [RecompLauncher](https://recomplauncher.com), with its `recomplauncher.json`.

## Quick start

1. **Start the launcher.** It looks for the game in Steam's libraries and in GOG's installs (GOG Galaxy and GOG's offline installer on Windows; the Heroic Games Launcher on Linux and macOS). If it doesn't find it, press **Browse…** and pick the game's folder: the one containing `bin_ship\DAOrigins.exe` and `packages`.
2. **Install what it says is missing.** Usually that's just a C compiler. The launcher offers to install one.
3. **Options** (optional). See [Options](#options) below.
4. **Build.** This compiles the game, which takes a few minutes. The result is `DAORecomp.exe` (Linux: `DAORecomp`) beside the launcher, with `DAORecomp.cfg` next to it, which records where your game and saves are.
5. **Run** starts the game. You can also start `DAORecomp.exe` directly.

A **Build** compiles only what changed since the last one, so a second Build is much quicker than the first. **Clear Cache** (left of Build) deletes what the launcher and the game have stored, so the next Build starts over; your saves are kept.

## Requirements

- **Dragon Age: Origins - Ultimate Edition** (version 1.05). Verified with the GOG edition: every build GOG Galaxy offers, from 2016's to the current one (2026's "CompatCfg" build; the builds since late 2024 changed only the program's load settings, not its code). The launcher checks that the folder has `bin_ship/DAOrigins.exe`, `packages/core` and `modules/single player` (by name, in any letter case), and compares only the code and data of `DAOrigins.exe`, the one file the recomp is made from, with the 1.05 program. Its other bytes (a large-address-aware patch, for example) and every other file can differ. Another edition works if its `DAOrigins.exe` holds that same program; the launcher tells you if it doesn't.
- **Clang** (the C compiler the game is built with). On Windows: LLVM-MinGW (the launcher offers to download it) or MSYS2's Clang; Visual C++ can't build the game. On Linux: `clang`. On macOS: Apple's command line tools (`xcode-select --install`).
- **A GPU with Vulkan** (1.0 or newer; 1.3 is best).
- **SDL2 (Linux):** the launcher's window and the game both use it; the launcher offers to install it when it is missing. The macOS app carries its own.

Saves and settings go into a `cdrive` folder in the launcher's data folder (`%LOCALAPPDATA%\daorecomp-launcher` on Windows, `~/.local/share/daorecomp-launcher` on Linux, `~/Library/Application Support/daorecomp-launcher` on macOS): the game's `Documents/BioWare/Dragon Age` is `cdrive/Users/Player/Documents/BioWare/Dragon Age` there. Your original game's saves are not touched; to continue one, copy its `Characters` folder into that one.

## Options

The options are saved between sessions. **Game Options** are passed to the game when it starts (no rebuild); most can also be changed while playing in the in-game options menu (**F1**). **Build Options** change how the game is compiled.

- **Resolution:** the launcher's **Resolution** and **Aspect Ratio** are what the game renders at. The game's own Video settings list resolutions up to 7680 x 4320 as well. **F11** switches fullscreen.
- **GUI Scale** (Options; also **GUI SCALE** in the F1 menu, live): Dragon Age: Origins keeps its menus and HUD at a fixed size in pixels, so above 1600 x 900 they get smaller and smaller on screen. At **1.00x** (the default) they keep the size they have at 1600 x 900 at any resolution, 1440p, 4K or 8K included, drawn from their vector shapes so text and icons stay sharp; the mouse cursor is scaled to match. 0.50x to 2.00x in steps of 0.05x. Below 900 lines the game's own layout is kept.
- **Anti-aliasing:** FXAA (default), TAA, FSR 3.1, FSR 4.1 (AMD) and DLSS (NVIDIA; its files are downloaded by the launcher, never bundled), with an Internal Resolution for upscaling.
- **FPS** and **VSync:** with VSync on (the default) each frame waits for the display. **FPS** caps the frame rate; **Uncapped (VSync)**, the default, leaves it to the display.
- **Brightness**, **Contrast**, **Saturation** of the game's picture, and **Music**, **Sound Effects** and **Voices** volumes.
- **Input Map:** controller and keyboard remapping. Controllers are read through SDL2.
- **Boosters** (Features & Mods > Boosters, off by default; no Build needed). With it on, the F1 menu's **BOOSTERS** rows turn each one on and off, as do the hotkeys you give them in **Input Map > Booster Hotkeys** (none by default: Dragon Age uses F1 to F5 and F9 itself). All start off; each change shows the states at the top left for a few seconds.
  - **Speed:** 1x to 8x in steps of 0.25x (a slider in the F1 menu; **Speedhack Button** in the Input Map can hold, toggle or cycle it). The game's own clock runs faster, so combat, movement and animations speed up at the full frame rate; no frames are skipped.
  - **Invincible:** the party takes no damage.
  - **One-Hit Kills:** enemies fall in one hit (those the story needs alive still survive).
  - **Unlimited Mana:** talents and spells cost no mana or stamina.
  - **Double XP:** twice the experience.
  - **Double Gold:** twice the money from loot and rewards (not from selling to merchants).

## Controls

The game's own: the left mouse button selects and uses the interface, the right button moves, attacks, talks and opens; **F5** quick saves and **F9** quick loads. On a phone or tablet a tap on the world moves or acts there and a tap on the interface presses it.

## Cutscenes

The game's Bink movies play as they are (the logos, the intro and the in-game movies), decoded by the runtime: nothing to convert.

## macOS

The macOS launcher is built by GitHub Actions on a Mac. Players have run it on their Macs, but it is developed without one, so reports are very welcome.

- **The game files:** copy the game's folder from a Windows PC (or from a CrossOver install), then pick it with **Browse…**.
- **What Build makes:** a native game for your Mac (ARM64 on Apple silicon, x86-64 on Intel) in `~/Library/Application Support/daorecomp-launcher/game`. **Run** starts it.
- The app carries MoltenVK (Vulkan on Metal) and SDL2, so there is nothing to install besides the command line tools.

## Cross-Compile

The **Cross-Compile** tab builds the game for another kind of device with the Options tab's options: **Linux ARM64**, **Android ARM64** (an APK the launcher writes and signs itself; keep `android_key.bin` and `android_cert.der` in its data folder, since Android updates the app only when it's signed by the same key), **iOS / iPadOS** (an .ipa to sideload; it needs Apple's iPhoneOS SDK in the data folder's `ios_sdk` folder) or **Windows ARM64**. It needs Clang and LLVM's linker (lld). Each output folder's `README.txt` has the steps. Copy the game's folder to the device as that file says (or turn on **Game Data in App**).

## What the download contains

- **The launcher program.** Packed inside it are:
  - **The translated game code:** C source files generated from the game program and compiled on your computer.
  - **The runtime those sources run on:** C sources for memory, threads, files, graphics (Vulkan), sound, input and movies, and the hand-written replacements of the game's DLLs.
  - **FFmpeg's libraries** (LGPL 2.1 or later) for the movies.
- **`THIRD_PARTY_LICENSES.txt`:** the licenses of the libraries and fonts in the launcher, and of FFmpeg, with where to get its source.

## Building the launcher

The launcher's sources are in [`launcher_src/`](launcher_src/). It's written in [Odin](https://odin-lang.org/) and is built inside the main project, because the bundle it carries (the translated code and the runtime) comes from that project's build.

## Thanks

- Everyone who tested and reported on [WhiteRecomp](https://github.com/ps4star/WhiteRecomp) and [AlbaRecomp](https://github.com/ps4star/AlbaRecomp): DAORecomp runs on the same runtime.
