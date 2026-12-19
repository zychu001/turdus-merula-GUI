# Turdus Merula GUI Linux release

## Choose the archive

- `TurdusMerulaGUI-Linux-v1.2-amd64.tar.gz` — Ubuntu/Debian/Fedora on Intel or AMD 64-bit (`x86_64`).
- `TurdusMerulaGUI-Linux-v1.2-arm64.tar.gz` — ARM64 Linux devices.

Both archives include the GUI, ten translations, `run.sh`, `install.sh`, the official matching Linux Turdus Merula tools in `bin/`, tool licenses, and empty `block/` and `image4/` folders.

## Start on Ubuntu x86_64

```sh
tar -xzf TurdusMerulaGUI-Linux-v1.2-amd64.tar.gz
cd TurdusMerulaGUI-Linux-v1.2-amd64/Linux
./run.sh
```

Install Tkinter first if Ubuntu reports that it is missing:

```sh
sudo apt update
sudo apt install python3-tk
```

The tool folder should remain the extracted `Linux` folder. It contains:

```text
Linux/bin/turdus_merula
Linux/bin/turdusra1n
Linux/block/
Linux/image4/
```

If the GUI displays `Tools missing`, the selected folder is wrong or one of those two executables is absent. The GUI now shows the exact missing path next to the status.

The amd64 package contains the official `turdus_m3rula_v1.3_1fc7203b_linux-amd64` tools from [sep.lol releases](https://sep.lol/releases/releases.html). The source package does not include third-party binaries.
