#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHERS_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
DESKTOP_FILE="$LAUNCHERS_DIR/turdus-merula-gui.desktop"

if ! python3 -c 'import tkinter' >/dev/null 2>&1; then
  printf 'Tkinter is required. Install your distribution package (for example python3-tk, python3-tkinter, or tk).\n' >&2
  exit 2
fi
mkdir -p "$LAUNCHERS_DIR"
python3 - "$SCRIPT_DIR" "$DESKTOP_FILE" <<'PY'
import sys
from pathlib import Path

folder = str(Path(sys.argv[1]).resolve())
desktop_file = Path(sys.argv[2])
escaped = folder.replace("\\", "\\\\").replace(" ", "\\ ")
escaped_path = folder.replace("\\", "\\\\").replace(" ", "\\s")
desktop_file.write_text(
    "[Desktop Entry]\n"
    "Type=Application\n"
    "Name=Turdus Merula GUI\n"
    "Comment=iPhone restore and downgrade interface\n"
    f"Exec={escaped}/run.sh\n"
    f"Path={escaped_path}\n"
    "Terminal=false\n"
    "Categories=Utility;\n",
    encoding="utf-8",
)
PY
chmod 644 "$DESKTOP_FILE"
printf 'Launcher created: %s\n' "$DESKTOP_FILE"
