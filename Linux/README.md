# Linux

The Linux interface is written in Python 3 using Tkinter. It needs no Python package downloads. On Debian/Ubuntu install `python3-tk`; on Fedora install `python3-tkinter`; on Arch Linux install `tk`.

Run `./run.sh`. The amd64 release package already includes Linux builds of `turdus_merula` and `turdusra1n` in `bin/`, so the default folder should show `Ready`. If you are using the source-only package, put compatible executables in `Linux/bin/` or select a parent folder containing `bin/turdus_merula` and `bin/turdusra1n` in the app. The macOS command line binaries cannot run on Linux.

The release is for Linux amd64/x86_64, matching a normal Intel or AMD Ubuntu installation. ARM64 Linux needs the official ARM64 Turdus Merula binaries instead.

Preferences and recent file paths are stored in `~/.config/turdus-merula-gui/settings.json` (or `$XDG_CONFIG_HOME/turdus-merula-gui/settings.json`). The app starts in English and includes the ten languages supplied in `localizations/`.

`./install.sh` creates a launcher in `~/.local/share/applications/`. No system-wide changes or administrator access are needed.
