# MCBE Multi-Instance

Open more than one Minecraft Bedrock window on the same PC, with the same account.

Made for add-on and world testing, where you want two or three clients open side by side.

## Why this exists

The Windows version of Bedrock only lets you open one window. If you launch it again, it just brings the first window back to the front.

That limit comes from the Store install, not from the game itself. A plain copy of the game folder can be started as many times as you like. This tool makes that copy for you, keeps it up to date, and starts extra windows from it.

## Requirements

- Windows 10 or 11
- Minecraft for Windows installed from the Microsoft Store or Xbox app (tested on 1.26.70)
- About 2 GB of free disk space for the copy

You need to own the game. No game files are included here.

## How to use

1. Download the zip from the [Releases](../../releases) page and unzip it anywhere.
2. Start Minecraft normally.
3. Double-click `Start-Minecraft.cmd`.

The first run copies the game files, which takes a moment. After that, each double-click opens one more window.

Windows may ask you to confirm before running the file the first time, because it was downloaded from the internet.

## Options

Run these from a terminal in the folder you unzipped:

| Command | What it does |
| --- | --- |
| `Start-Minecraft.cmd` | Open one extra window |
| `Start-Minecraft.cmd -Count 2` | Open two extra windows |
| `Start-Minecraft.cmd -Edition preview` | Use Minecraft Preview instead |
| `Start-Minecraft.cmd -Status` | Show the game version and which windows are open |
| `Start-Minecraft.cmd -Close` | Close the extra windows |
| `Start-Minecraft.cmd -Resync` | Copy the game files again from scratch |
| `Start-Minecraft.cmd -Root D:\MCBE-Multi` | Keep the copy somewhere else |

## Good to know

- **Don't open the same world in two windows.** Each window should load a different world, or the world can be damaged.
- **Everything is shared.** All windows use your normal Minecraft data folder, so they see the same worlds, resource packs and behavior packs.
- **Settings are shared too.** A setting changed in one window can be overwritten by another window when it closes.
- **Game updates are handled.** When Minecraft updates, the next run refreshes the copy. Close the extra windows first.
- **It uses memory.** Each window is a full copy of the game running.

## Uninstall

Delete the `C:\MCBE-Multi` folder and the folder you unzipped. Nothing else is changed on your PC, and your normal Minecraft install is never touched.

## Disclaimer

This is an unofficial tool. It is not made by, endorsed by, or connected to Mojang or Microsoft. Use it at your own risk.

## License

MIT. See [LICENSE](LICENSE).
