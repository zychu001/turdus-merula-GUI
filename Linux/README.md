# Linux

The Linux interface is written in Python 3 using Tkinter. It needs no Python package downloads. On Debian/Ubuntu install `python3-tk`; on Fedora install `python3-tkinter`; on Arch Linux install `tk`.

Run `./run.sh`. The app uses Linux builds of `turdus_merula` and `turdusra1n`. Put the executables in `Linux/bin/` or select a parent folder containing `bin/turdus_merula` and `bin/turdusra1n` in the app. The macOS command line binaries cannot run on Linux.

Preferences and recent file paths are stored in `~/.config/turdus-merula-gui/settings.json` (or `$XDG_CONFIG_HOME/turdus-merula-gui/settings.json`). The app starts in English and includes the ten languages supplied in `localizations/`.

`./install.sh` creates a launcher in `~/.local/share/applications/`. No system-wide changes or administrator access are needed.
