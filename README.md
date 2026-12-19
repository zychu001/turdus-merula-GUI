[RELEASE-NOTES-Linux-v1.2.md](https://github.com/user-attachments/files/36578028/RELEASE-NOTES-Linux-v1.2.md)
# Turdus Merula GUI v1.2 — Linux

Linux release package for Turdus Merula GUI.

## Included

- Python 3 + Tkinter GUI source
- `run.sh` launcher
- `install.sh` desktop launcher installer
- ten localizations
- `Linux/bin/` placeholder for Linux builds of `turdus_merula` and `turdusra1n`

## Requirements

- Python 3
- Tkinter (`python3-tk` on Debian/Ubuntu, `python3-tkinter` on Fedora, or `tk` on Arch)
- Linux builds of `turdus_merula` and `turdusra1n`

## Run

```sh
tar -xzf TurdusMerulaGUI-Linux-v1.2.tar.gz
cd TurdusMerulaGUI-Linux-v1.2/Linux
./run.sh
```

Put the Linux command-line tools in `Linux/bin/`, or select their parent folder in the app. The macOS binaries are not included because they cannot run on Linux.

## Install launcher

```sh
./install.sh
```

This creates a per-user desktop launcher under `~/.local/share/applications/` and does not require administrator access.
