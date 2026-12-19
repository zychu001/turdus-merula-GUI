#!/usr/bin/env python3
"""Turdus Merula GUI for Linux. Requires Linux builds of turdus_merula/turdusra1n."""

from __future__ import annotations

import json
import os
import queue
import re
import subprocess
import sys
import threading
from pathlib import Path
import tkinter as tk
from tkinter import filedialog, messagebox, ttk


APP_NAME = "Turdus Merula GUI"
ACCENT = "#2478e8"
BG = "#f3f6fb"
CARD = "#ffffff"
INK = "#17243a"
MUTED = "#65748b"
LANGUAGES = {
    "en": "English", "pl": "Polski", "de": "Deutsch", "ru": "Русский",
    "es": "Español", "fr": "Français", "it": "Italiano", "pt": "Português",
    "ja": "日本語", "zh-Hans": "简体中文",
}
BASE_DIR = Path(__file__).resolve().parent
CONFIG_DIR = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "turdus-merula-gui"
CONFIG_FILE = CONFIG_DIR / "settings.json"


def load_strings(language: str) -> dict[str, str]:
    folder = BASE_DIR / "localizations" / f"{language}.lproj" / "Localizable.strings"
    if not folder.is_file():
        return {}
    content = folder.read_text(encoding="utf-8", errors="replace")
    pairs = re.findall(r'"((?:\\.|[^"\\])*)"\s*=\s*"((?:\\.|[^"\\])*)"\s*;', content)
    result: dict[str, str] = {}
    for key, value in pairs:
        result[json.loads(f'"{key}"')] = json.loads(f'"{value}"')
    return result


class TurdusGUI:
    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        self.root.title(APP_NAME)
        self.root.geometry("1100x800")
        self.root.minsize(900, 690)
        self.root.configure(bg=BG)

        self.settings = self._read_settings()
        self.language = tk.StringVar(value=self.settings.get("language", "en"))
        self.strings = load_strings(self.language.get())
        self.page = tk.StringVar(value="main")
        self.display_mode = tk.StringVar(value=self.settings.get("display_mode", "simple"))
        self.tool_folder = tk.StringVar(value=self.settings.get("tool_folder", str(BASE_DIR)))
        self.ipsw = tk.StringVar(value=self.settings.get("ipsw", ""))
        self.shsh = tk.StringVar(value=self.settings.get("shsh", ""))
        self.generator = tk.StringVar(value=self.settings.get("generator", ""))
        self.shc = tk.StringVar(value=self.settings.get("shc", ""))
        self.chip = tk.StringVar(value=self.settings.get("chip", "A10 / A10X"))
        self.method = tk.StringVar(value=self.settings.get("method", "Tethered"))
        self.ecid = tk.StringVar(value=self.settings.get("ecid", ""))
        self.cache_path = tk.StringVar(value=self.settings.get("cache_path", ""))
        self.variant = tk.StringVar(value=self.settings.get("variant", ""))
        self.allow_unsupported = tk.BooleanVar(value=self.settings.get("allow_unsupported", False))
        self.enable_serial = tk.BooleanVar(value=self.settings.get("enable_serial", False))
        self.iboot = tk.StringVar(value=self.settings.get("iboot", ""))
        self.signed_sep = tk.StringVar(value=self.settings.get("signed_sep", ""))
        self.target_sep = tk.StringVar(value=self.settings.get("target_sep", ""))
        self.running = False
        self.process: subprocess.Popen[str] | None = None
        self.output_queue: queue.Queue[tuple[str, str]] = queue.Queue()
        self.log_text: tk.Text | None = None
        self.log_visible = self.display_mode.get() == "verbose"
        self.progress = tk.DoubleVar(value=0.0)
        self.stage = tk.StringVar(value=self.tr("Gotowe do rozpoczęcia"))
        self.status = tk.StringVar(value=self.tr("Gotowy"))
        self.needs_input = False
        self.input_entry_var = tk.StringVar()
        if not Path(self.signed_sep.get()).is_file():
            candidates = self.signed_sep_candidates()
            if candidates:
                self.signed_sep.set(str(candidates[0]))

        self._configure_style()
        self.render()
        self.root.protocol("WM_DELETE_WINDOW", self.close)
        self.root.after(100, self.poll_output)

    def tr(self, key: str) -> str:
        return self.strings.get(key, key)

    @staticmethod
    def _read_settings() -> dict:
        try:
            return json.loads(CONFIG_FILE.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return {}

    def save_settings(self) -> None:
        CONFIG_DIR.mkdir(parents=True, exist_ok=True)
        data = {
            "language": self.language.get(), "display_mode": self.display_mode.get(),
            "tool_folder": self.tool_folder.get(), "ipsw": self.ipsw.get(),
            "shsh": self.shsh.get(), "generator": self.generator.get(), "shc": self.shc.get(),
            "chip": self.chip.get(), "method": self.method.get(), "ecid": self.ecid.get(),
            "cache_path": self.cache_path.get(), "variant": self.variant.get(),
            "allow_unsupported": self.allow_unsupported.get(), "enable_serial": self.enable_serial.get(),
            "iboot": self.iboot.get(), "signed_sep": self.signed_sep.get(), "target_sep": self.target_sep.get(),
        }
        try:
            CONFIG_DIR.mkdir(parents=True, exist_ok=True)
            CONFIG_FILE.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
        except OSError as error:
            self.append_log(f"\nCould not save settings: {error}\n")

    def _configure_style(self) -> None:
        style = ttk.Style(self.root)
        try:
            style.theme_use("clam")
        except tk.TclError:
            pass
        style.configure("TFrame", background=BG)
        style.configure("Card.TFrame", background=CARD)
        style.configure("TLabel", background=BG, foreground=INK, font=("TkDefaultFont", 10))
        style.configure("Card.TLabel", background=CARD, foreground=INK, font=("TkDefaultFont", 10))
        style.configure("Muted.TLabel", background=CARD, foreground=MUTED, font=("TkDefaultFont", 9))
        style.configure("Footer.TLabel", background=BG, foreground=MUTED, font=("TkDefaultFont", 9))
        style.configure("Title.TLabel", background=BG, foreground=INK, font=("TkDefaultFont", 22, "bold"))
        style.configure("Subtitle.TLabel", background=BG, foreground=MUTED, font=("TkDefaultFont", 10))
        style.configure("CardTitle.TLabel", background=CARD, foreground=INK, font=("TkDefaultFont", 12, "bold"))
        style.configure("Accent.TButton", font=("TkDefaultFont", 10, "bold"), foreground="#ffffff", background=ACCENT, padding=(14, 9))
        style.map("Accent.TButton", background=[("active", "#1764ca"), ("disabled", "#a8c7f5")])
        style.configure("TButton", padding=(10, 7))
        style.configure("Horizontal.TProgressbar", troughcolor="#e2eaf5", background=ACCENT, bordercolor="#e2eaf5", lightcolor=ACCENT, darkcolor=ACCENT)
        style.configure("TEntry", padding=7)
        style.configure("TCombobox", padding=6)
        style.configure("TCheckbutton", background=CARD, foreground=INK)

    def render(self) -> None:
        for child in self.root.winfo_children():
            child.destroy()
        self.strings = load_strings(self.language.get())
        shell = ttk.Frame(self.root, padding=(24, 18, 24, 8))
        shell.pack(fill="both", expand=True)
        self._header(shell)
        nav = ttk.Frame(shell)
        nav.pack(fill="x", pady=(16, 12))
        self._nav_button(nav, self.tr("Ogólne"), "main")
        self._nav_button(nav, self.tr("Zaawansowane"), "settings")
        body = ttk.Frame(shell)
        body.pack(fill="both", expand=True)
        if self.page.get() == "main":
            self._main_page(body)
        else:
            self._settings_page(body)
        self.footer = ttk.Label(shell, text="By zychu_1", style="Footer.TLabel", anchor="center")
        self.footer.pack(fill="x", pady=(6, 0))

    def _header(self, parent: ttk.Frame) -> None:
        row = ttk.Frame(parent)
        row.pack(fill="x")
        mark = tk.Label(row, text="↓", bg=ACCENT, fg="white", font=("TkDefaultFont", 21, "bold"), width=3, height=1)
        mark.pack(side="left", padx=(0, 13), ipady=5)
        title_box = ttk.Frame(row)
        title_box.pack(side="left", fill="x", expand=True)
        ttk.Label(title_box, text="Turdus Merula", style="Title.TLabel").pack(anchor="w")
        ttk.Label(title_box, text=self.tr("GUI do restore i downgrade’u iPhone’a"), style="Subtitle.TLabel").pack(anchor="w", pady=(2, 0))
        ttk.Label(row, textvariable=self.status, foreground=ACCENT, font=("TkDefaultFont", 10, "bold")).pack(side="right", padx=(8, 0))

    def _nav_button(self, parent: ttk.Frame, label: str, page: str) -> None:
        active = self.page.get() == page
        button = ttk.Button(parent, text=label, command=lambda: self.change_page(page), style="Accent.TButton" if active else "TButton")
        button.pack(side="left", padx=(0, 8))

    def change_page(self, page: str) -> None:
        self.page.set(page)
        self.save_settings()
        self.render()

    def _card(self, parent: ttk.Frame, title: str, subtitle: str | None = None) -> ttk.Frame:
        card = ttk.Frame(parent, style="Card.TFrame", padding=16)
        card.pack(fill="x", pady=(0, 12))
        ttk.Label(card, text=title, style="CardTitle.TLabel").pack(anchor="w")
        if subtitle:
            ttk.Label(card, text=subtitle, style="Muted.TLabel", wraplength=950).pack(anchor="w", pady=(3, 10))
        else:
            ttk.Frame(card, style="Card.TFrame", height=8).pack()
        return card

    def _browse_row(self, parent: ttk.Frame, label: str, variable: tk.StringVar, command, folder=False) -> None:
        row = ttk.Frame(parent, style="Card.TFrame")
        row.pack(fill="x", pady=4)
        ttk.Label(row, text=label, style="Card.TLabel", width=19, anchor="w").pack(side="left")
        ttk.Entry(row, textvariable=variable).pack(side="left", fill="x", expand=True, padx=8)
        ttk.Button(row, text=self.tr("Wybierz…"), command=command).pack(side="left")

    def _main_page(self, parent: ttk.Frame) -> None:
        tool_card = self._card(parent, self.tr("Folder narzędzia"), self.tr("Folder powinien zawierać bin/turdus_merula oraz bin/turdusra1n."))
        self._browse_row(tool_card, self.tr("Folder narzędzia"), self.tool_folder, self.choose_tool_folder, folder=True)
        self.tool_state = ttk.Label(tool_card, style="Muted.TLabel")
        self.tool_state.pack(anchor="w", pady=(7, 0))
        self._update_tool_status()

        setup = self._card(parent, self.tr("Konfiguracja restore’u"), self.tr("Wybierz generację urządzenia i metodę downgrade’u."))
        row = ttk.Frame(setup, style="Card.TFrame")
        row.pack(fill="x")
        ttk.Label(row, text=self.tr("Urządzenie"), style="Card.TLabel", width=19, anchor="w").pack(side="left")
        chip = ttk.Combobox(row, textvariable=self.chip, values=["A9 / A9X", "A10 / A10X"], state="readonly", width=16)
        chip.pack(side="left", padx=(8, 20))
        chip.bind("<<ComboboxSelected>>", lambda _event: self.save_settings())
        ttk.Label(row, text=self.tr("Metoda"), style="Card.TLabel").pack(side="left")
        method = ttk.Combobox(row, textvariable=self.method, values=["Tethered", "With saved SHSH"], state="readonly", width=20)
        method.pack(side="left", padx=8)
        method.bind("<<ComboboxSelected>>", lambda _event: self.save_settings())

        self._browse_row(setup, self.tr("Firmware IPSW"), self.ipsw, self.choose_ipsw)
        self._browse_row(setup, self.tr("Plik SHSH2"), self.shsh, self.choose_shsh)
        row = ttk.Frame(setup, style="Card.TFrame")
        row.pack(fill="x", pady=4)
        ttk.Label(row, text=self.tr("Generator nonce"), style="Card.TLabel", width=19, anchor="w").pack(side="left")
        ttk.Entry(row, textvariable=self.generator).pack(side="left", fill="x", expand=True, padx=8)
        ttk.Label(row, text=self.tr("Blok SHC"), style="Card.TLabel").pack(side="left", padx=(8, 4))
        ttk.Entry(row, textvariable=self.shc, width=28).pack(side="left", fill="x", expand=True)
        ttk.Button(row, text="…", width=3, command=self.choose_shc).pack(side="left", padx=(5, 0))

        actions = ttk.Frame(setup, style="Card.TFrame")
        actions.pack(fill="x", pady=(12, 0))
        self._button(actions, self.tr("Uruchom DFU"), self.prepare_dfu)
        self._button(actions, self.tr("Pobierz blok SHC"), self.acquire_shc)
        self._button(actions, self.tr("Restore…"), self.restore, accent=True)

        progress = self._card(parent, self.tr("Przywróć iPhone’a"), self.tr("GUI uruchomi Turdus Merula z wybraną metodą. Operacja może wymazać dane."))
        ttk.Label(progress, textvariable=self.stage, style="Card.TLabel").pack(anchor="w")
        self.progress_widget = ttk.Progressbar(progress, variable=self.progress, maximum=100, mode="determinate")
        self.progress_widget.pack(fill="x", pady=(8, 4))
        bar = ttk.Frame(progress, style="Card.TFrame")
        bar.pack(fill="x")
        self.percent_label = ttk.Label(bar, text="0%", style="Muted.TLabel")
        self.percent_label.pack(side="left")
        self._button(bar, self.tr("Pokaż log"), self.toggle_log)
        self._button(bar, self.tr("Zapisz log…"), self.save_log)
        self._button(bar, self.tr("Zatrzymaj"), self.stop_process)
        self.log_frame = ttk.Frame(parent, style="Card.TFrame", padding=8)
        if self.log_visible:
            self._show_log()

    def _button(self, parent: ttk.Frame, title: str, command, accent=False) -> None:
        button = ttk.Button(parent, text=title, command=command, style="Accent.TButton" if accent else "TButton")
        button.pack(side="left", padx=(0, 8))

    def _settings_page(self, parent: ttk.Frame) -> None:
        general = self._card(parent, self.tr("Ustawienia"), self.tr("Dopasuj widok i ustawienia restore’u."))
        row = ttk.Frame(general, style="Card.TFrame")
        row.pack(fill="x", pady=4)
        ttk.Label(row, text=self.tr("Język aplikacji"), style="Card.TLabel", width=22, anchor="w").pack(side="left")
        language_box = ttk.Combobox(row, textvariable=self.language, values=list(LANGUAGES), state="readonly", width=20)
        language_box.pack(side="left", padx=8)
        language_box.bind("<<ComboboxSelected>>", self.change_language)
        ttk.Label(row, text=LANGUAGES.get(self.language.get(), "English"), style="Muted.TLabel").pack(side="left", padx=6)
        row = ttk.Frame(general, style="Card.TFrame")
        row.pack(fill="x", pady=4)
        ttk.Label(row, text=self.tr("Widok postępu"), style="Card.TLabel", width=22, anchor="w").pack(side="left")
        mode = ttk.Combobox(row, textvariable=self.display_mode, values=["simple", "verbose"], state="readonly", width=20)
        mode.pack(side="left", padx=8)
        mode.bind("<<ComboboxSelected>>", self.change_display_mode)
        ttk.Label(row, text=self.tr("Pasek postępu i aktualny etap") + " / " + self.tr("Pełny terminal i szczegółowy log"), style="Muted.TLabel").pack(side="left", padx=6)

        advanced = self._card(parent, self.tr("Zaawansowane"), self.tr("Dodatkowe parametry przekazywane do turdus_merula."))
        self._settings_entry(advanced, "ECID", self.ecid)
        self._browse_row(advanced, self.tr("Folder cache"), self.cache_path, self.choose_cache, folder=True)
        self._settings_entry(advanced, self.tr("Wariant firmware’u"), self.variant)
        ttk.Checkbutton(advanced, text=self.tr("Wymuś nieobsługiwany firmware"), variable=self.allow_unsupported, command=self.save_settings).pack(anchor="w", pady=5)
        ttk.Checkbutton(advanced, text=self.tr("Włącz wyjście serial"), variable=self.enable_serial, command=self.save_settings).pack(anchor="w", pady=5)

        boot = self._card(parent, self.tr("Uruchom tethered po restore"), self.tr("Wybierz pliki iBoot oraz SEP z folderu image4/ utworzonego przez restore."))
        self._browse_row(boot, "iBoot.img4", self.iboot, lambda: self.choose_file(self.iboot, "iBoot.img4"))
        self._browse_row(boot, "signed-SEP.img4", self.signed_sep, lambda: self.choose_file(self.signed_sep, "signed-SEP.img4"))
        find_row = ttk.Frame(boot, style="Card.TFrame")
        find_row.pack(fill="x", pady=4)
        self._button(find_row, self.tr("Znajdź signed SEP w image4"), self.find_signed_sep)
        self._browse_row(boot, "Target SEP.im4p", self.target_sep, lambda: self.choose_file(self.target_sep, "*.im4p"))
        self._button(boot, self.tr("Uruchom tethered"), self.tethered_boot, accent=True)
        self._button(boot, self.tr("Zapomnij pliki"), self.forget_files)

    def _settings_entry(self, parent: ttk.Frame, title: str, variable: tk.StringVar) -> None:
        row = ttk.Frame(parent, style="Card.TFrame")
        row.pack(fill="x", pady=4)
        ttk.Label(row, text=title, style="Card.TLabel", width=22, anchor="w").pack(side="left")
        ttk.Entry(row, textvariable=variable).pack(side="left", fill="x", expand=True, padx=8)

    def change_language(self, _event=None) -> None:
        self.save_settings()
        self.render()

    def change_display_mode(self, _event=None) -> None:
        self.log_visible = self.display_mode.get() == "verbose"
        self.save_settings()
        self.render()

    def _show_log(self) -> None:
        for child in self.log_frame.winfo_children():
            child.destroy()
        self.log_frame.pack(fill="both", expand=True, pady=(0, 8))
        self.log_text = tk.Text(self.log_frame, height=9, bg="#111b2b", fg="#d9e8ff", insertbackground="white", wrap="word", relief="flat", font=("TkFixedFont", 9))
        self.log_text.pack(fill="both", expand=True)
        self.log_text.insert("end", getattr(self, "log_buffer", ""))
        self.log_text.see("end")
        self.input_row = ttk.Frame(self.log_frame, style="Card.TFrame")
        ttk.Label(self.input_row, text=self.tr("Proces czeka na odpowiedź:"), style="Card.TLabel").pack(side="left", padx=(2, 8))
        entry = ttk.Entry(self.input_row, textvariable=self.input_entry_var)
        entry.pack(side="left", fill="x", expand=True)
        entry.bind("<Return>", lambda _event: self.send_entry())
        ttk.Button(self.input_row, text=self.tr("Wyślij"), command=self.send_entry).pack(side="left", padx=(8, 0))
        if self.needs_input:
            self.input_row.pack(fill="x", pady=(8, 0))

    def toggle_log(self) -> None:
        self.log_visible = not self.log_visible
        if self.log_visible:
            self._show_log()
        else:
            self.log_frame.pack_forget()

    def append_log(self, text: str) -> None:
        self.log_buffer = getattr(self, "log_buffer", "") + text
        if len(self.log_buffer) > 120_000:
            self.log_buffer = self.log_buffer[-100_000:]
        if self.log_text and self.log_text.winfo_exists():
            self.log_text.insert("end", text)
            self.log_text.see("end")

    def choose_tool_folder(self) -> None:
        value = filedialog.askdirectory(initialdir=self.tool_folder.get() or str(Path.home()), title=self.tr("Wybierz folder Turdus Merula"))
        if value:
            self.tool_folder.set(value)
            self.save_settings()
            self._update_tool_status()

    def choose_file(self, variable: tk.StringVar, pattern: str) -> None:
        value = filedialog.askopenfilename(initialdir=self._initial_dir(variable.get()), filetypes=[("Files", pattern), ("All files", "*.*")])
        if value:
            variable.set(value)
            self.save_settings()

    def choose_ipsw(self) -> None:
        self.choose_file(self.ipsw, "*.ipsw")

    def choose_shsh(self) -> None:
        self.choose_file(self.shsh, "*.shsh2 *.shsh")

    def choose_shc(self) -> None:
        self.choose_file(self.shc, "*.bin")

    def choose_cache(self) -> None:
        value = filedialog.askdirectory(initialdir=self._initial_dir(self.cache_path.get()), title=self.tr("Wybierz folder cache"))
        if value:
            self.cache_path.set(value)
            self.save_settings()

    @staticmethod
    def _initial_dir(path: str) -> str:
        candidate = Path(path).expanduser() if path else Path.home()
        return str(candidate if candidate.is_dir() else candidate.parent)

    def tool_paths(self) -> tuple[Path, Path]:
        folder = Path(self.tool_folder.get()).expanduser()
        return folder / "bin/turdus_merula", folder / "bin/turdusra1n"

    def signed_sep_candidates(self) -> list[Path]:
        folder = Path(self.tool_folder.get()).expanduser() / "image4"
        try:
            candidates = [p for p in folder.iterdir() if p.is_file() and p.name.lower().endswith("signed-sep.img4")]
            return sorted(candidates, key=lambda p: p.stat().st_mtime, reverse=True)
        except OSError:
            return []

    def find_signed_sep(self, show_dialog: bool = True) -> bool:
        candidates = self.signed_sep_candidates()
        if not candidates:
            if show_dialog:
                messagebox.showinfo(self.tr("signed-SEP.img4"), self.tr("Nie znaleziono signed-SEP.img4. Wykonaj restore — plik powinien pojawić się w folderze image4."))
            return False
        self.signed_sep.set(str(candidates[0]))
        self.save_settings()
        self.append_log(f"\n{self.tr('Znaleziono signed SEP w image4:')} {candidates[0]}\n")
        return True

    def _update_tool_status(self) -> None:
        if not hasattr(self, "tool_state"):
            return
        turdus, ra1n = self.tool_paths()
        ready = turdus.is_file() and os.access(turdus, os.X_OK) and ra1n.is_file() and os.access(ra1n, os.X_OK)
        if ready:
            message = "● " + self.tr("Gotowy")
        else:
            missing = []
            if not turdus.is_file() or not os.access(turdus, os.X_OK):
                missing.append("bin/turdus_merula")
            if not ra1n.is_file() or not os.access(ra1n, os.X_OK):
                missing.append("bin/turdusra1n")
            message = "● " + self.tr("Brak narzędzi") + " — " + ", ".join(missing)
        self.tool_state.configure(text=message, foreground=("#168452" if ready else "#b76816"))

    def validate_tools(self) -> bool:
        self._update_tool_status()
        turdus, ra1n = self.tool_paths()
        if not (turdus.is_file() and os.access(turdus, os.X_OK) and ra1n.is_file() and os.access(ra1n, os.X_OK)):
            messagebox.showerror(self.tr("Brak narzędzi"), self.tr("Nie znaleziono wykonywalnych binariów. Wskaż folder zawierający bin/turdus_merula i bin/turdusra1n."))
            return False
        return True

    def _run(self, executable: Path, args: list[str], stage: str) -> None:
        if self.running:
            return
        self.running = True
        self.needs_input = False
        self.progress.set(0)
        self.percent_label.configure(text="0%")
        self.stage.set(stage)
        self.status.set(self.tr("Działa…"))
        self.append_log(f"\n$ {executable.name} {' '.join(map(self._quote, args))}\n")
        try:
            self.process = subprocess.Popen(
                [str(executable), *args], cwd=self.tool_folder.get(), stdin=subprocess.PIPE,
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace", bufsize=1,
            )
        except OSError as error:
            self.running = False
            self.status.set(self.tr("Błąd"))
            self.append_log(f"Could not start process: {error}\n")
            return

        def reader() -> None:
            assert self.process and self.process.stdout
            for line in self.process.stdout:
                self.output_queue.put(("line", line))
            code = self.process.wait()
            self.output_queue.put(("exit", str(code)))

        threading.Thread(target=reader, daemon=True).start()

    @staticmethod
    def _quote(value: str) -> str:
        return '"' + value.replace('"', '\\"') + '"' if any(c.isspace() for c in value) else value

    def prepare_dfu(self) -> None:
        if not self.validate_tools():
            return
        _, ra1n = self.tool_paths()
        args = ["-D"]
        if self.method.get() == "With saved SHSH" and not (self.chip.get().startswith("A9") and not self.shc.get().strip()):
            if not self.generator.get().strip():
                messagebox.showwarning(self.tr("Generator nonce"), self.tr("Brakuje generatora nonce."))
                return
            args += ["-b", self.generator.get().strip()]
        if self.display_mode.get() == "verbose":
            args.append("-v")
        self._run(ra1n, args, self.tr("Przygotowanie trybu DFU"))

    def acquire_shc(self) -> None:
        if not self.validate_tools() or not self.ipsw.get().strip():
            messagebox.showwarning(self.tr("Wybierz IPSW"), self.tr("Dla A9/A9X wybierz prawidłowy IPSW i folder narzędzia."))
            return
        turdus, _ = self.tool_paths()
        args = ["--get-shcblock", self.ipsw.get().strip()]
        if self.display_mode.get() == "verbose":
            args.insert(0, "-d")
        self._run(turdus, args, self.tr("Pobieranie bloku SHC"))

    def restore(self) -> None:
        if not self.validate_tools():
            return
        ipsw = Path(self.ipsw.get()).expanduser()
        if not ipsw.is_file() or ipsw.suffix.lower() != ".ipsw":
            messagebox.showwarning(self.tr("Wybierz IPSW"), self.tr("Wybierz prawidłowy plik IPSW."))
            return
        args: list[str] = []
        if self.method.get() == "Tethered":
            args.append("-o")
        else:
            if not Path(self.shsh.get()).is_file() or not self.generator.get().strip():
                messagebox.showwarning(self.tr("Plik SHSH2"), self.tr("Wybierz SHSH2 i wpisz generator nonce."))
                return
            args += ["-w", "--load-shsh", self.shsh.get().strip()]
        if self.chip.get().startswith("A9"):
            if not Path(self.shc.get()).is_file():
                messagebox.showwarning(self.tr("Blok SHC"), self.tr("Dla A9/A9X najpierw pobierz i wskaż blok SHC."))
                return
            args += ["--load-shcblock", self.shc.get().strip()]
        if self.ecid.get().strip():
            args += ["--ecid", self.ecid.get().strip()]
        if self.cache_path.get().strip():
            args += ["--cache-path", self.cache_path.get().strip()]
        if self.variant.get().strip():
            args += ["--variant", self.variant.get().strip()]
        if self.enable_serial.get():
            args.append("--enable-serial")
        if self.allow_unsupported.get():
            args.append("--allow-unsupport")
        args.append("--plain-progress" if self.display_mode.get() == "simple" else "--debug")
        args.append(str(ipsw))
        if not messagebox.askyesno(self.tr("Restore może skasować dane"), self.tr("Turdus Merula może bezpowrotnie wymazać zawartość iPhone’a. Upewnij się, że masz kopię zapasową i właściwy IPSW dla tego urządzenia. Kontynuować?")):
            return
        turdus, _ = self.tool_paths()
        self._run(turdus, args, self.tr("Przywracanie iPhone’a"))

    def tethered_boot(self) -> None:
        if not self.validate_tools():
            return
        _, ra1n = self.tool_paths()
        files = [self.iboot.get(), self.signed_sep.get(), self.target_sep.get()]
        if not all(Path(value).is_file() for value in files):
            messagebox.showwarning(self.tr("Uruchom tethered po restore"), self.tr("Uzupełnij pliki iBoot, signed SEP oraz SEP dla docelowego systemu."))
            return
        args = ["-t", files[0], "-i", files[1], "-p", files[2]]
        if self.display_mode.get() == "verbose":
            args.append("-v")
        self._run(ra1n, args, self.tr("Tethered boot"))

    def poll_output(self) -> None:
        try:
            while True:
                kind, value = self.output_queue.get_nowait()
                if kind == "line":
                    self.append_log(value)
                    self.parse_progress(value.rstrip())
                    low = value.lower()
                    if "[y/n]" in low or "(y/n)" in low or (value.rstrip().endswith("?") and any(w in low for w in ("continue", "proceed", "restore"))):
                        self.needs_input = True
                        self.log_visible = True
                        if self.page.get() == "main":
                            self._show_log()
                else:
                    code = int(value)
                    self.running = False
                    self.needs_input = False
                    self.status.set(self.tr("Zakończono") if code == 0 else f'{self.tr("Błąd")} ({code})')
                    self.stage.set(self.tr("Zakończono pomyślnie") if code == 0 else self.tr("Proces zakończony z błędem"))
                    if code == 0:
                        self.progress.set(100)
                        self.percent_label.configure(text="100%")
                    self.append_log(f"\n{self.tr('Proces zakończony, kod:')} {code}.\n")
                    if self.chip.get().startswith("A9"):
                        self._discover_shc()
                    else:
                        self.find_signed_sep(show_dialog=False)
        except queue.Empty:
            pass
        self.root.after(100, self.poll_output)

    def parse_progress(self, line: str) -> None:
        found = re.search(r"progress:\s*(\d+)\s+([0-9.]+)", line)
        if found:
            fraction = float(found.group(2))
            self.stage.set(f"{self.tr('Etap restore’u')} {found.group(1)}")
            self.progress.set(max(0, min(100, fraction * 100)))
            self.percent_label.configure(text=f"{int(self.progress.get())}%")
            return
        found = re.search(r"([^:]+):\s*([0-9.]+)\s*%?$", line)
        if found:
            value = float(found.group(2))
            if 0 <= value <= 100:
                self.stage.set(found.group(1).strip())
                self.progress.set(value)
                self.percent_label.configure(text=f"{int(value)}%")

    def _discover_shc(self) -> None:
        folder = Path(self.tool_folder.get()) / "block"
        files = sorted(folder.glob("*.bin"), key=lambda p: p.stat().st_mtime, reverse=True) if folder.is_dir() else []
        if files:
            self.shc.set(str(files[0]))
            self.save_settings()

    def send_input(self, value: str = "y") -> None:
        if self.process and self.process.stdin:
            try:
                self.process.stdin.write(value + "\n")
                self.process.stdin.flush()
                self.append_log("> " + value + "\n")
                self.needs_input = False
            except OSError as error:
                self.append_log(f"\nCould not send input: {error}\n")

    def send_entry(self) -> None:
        value = self.input_entry_var.get().strip()
        if value:
            self.send_input(value)
            self.input_entry_var.set("")
        if hasattr(self, "input_row"):
            self.input_row.pack_forget()

    def stop_process(self) -> None:
        if self.process and self.process.poll() is None:
            self.process.terminate()

    def save_log(self) -> None:
        path = filedialog.asksaveasfilename(defaultextension=".log", initialfile="turdus-merula.log", filetypes=[("Log file", "*.log"), ("Text", "*.txt")])
        if path:
            Path(path).write_text(getattr(self, "log_buffer", ""), encoding="utf-8")

    def forget_files(self) -> None:
        for variable in (self.ipsw, self.shsh, self.shc, self.generator, self.iboot, self.signed_sep, self.target_sep):
            variable.set("")
        self.save_settings()

    def close(self) -> None:
        self.save_settings()
        if self.process and self.process.poll() is None:
            if messagebox.askyesno(APP_NAME, self.tr("Proces aktywny. Zatrzymać go i zamknąć aplikację?")):
                self.process.terminate()
            else:
                return
        self.root.destroy()


def main() -> int:
    if sys.platform != "linux":
        print("This GUI port targets Linux. Use the native SwiftUI project in macOS/ on macOS.", file=sys.stderr)
        return 2
    try:
        root = tk.Tk()
    except tk.TclError as error:
        print(f"Could not open Tk GUI: {error}. Install the python3-tk package.", file=sys.stderr)
        return 2
    TurdusGUI(root)
    root.mainloop()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
