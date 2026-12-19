#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PYTHON="${PYTHON:-python3}"

if ! command -v "$PYTHON" >/dev/null 2>&1; then
  printf 'Python 3 is required. Install python3 and run this script again.\n' >&2
  exit 2
fi
if ! "$PYTHON" -c 'import tkinter' >/dev/null 2>&1; then
  printf 'Tkinter is missing. Install your distribution package (for example python3-tk, python3-tkinter, or tk).\n' >&2
  exit 2
fi
exec "$PYTHON" "$SCRIPT_DIR/turdus_merula_gui.py" "$@"
