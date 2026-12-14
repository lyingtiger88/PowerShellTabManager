from __future__ import annotations

import json
import os
import shutil
import subprocess
import tempfile
import tkinter as tk
from datetime import datetime
from pathlib import Path
from tkinter import messagebox, ttk
from uuid import uuid4


APP_NAME = "PowerShell Tab Manager"
AUTOSAVE_DELAY_MS = 700
BACKUP_INTERVAL_MS = 10 * 60 * 1000


def get_data_dir() -> Path:
    base = os.environ.get("APPDATA")
    root = Path(base) if base else Path.home()
    folder = root / "PowerShellTabManager"
    folder.mkdir(parents=True, exist_ok=True)
    return folder


DATA_DIR = get_data_dir()
DATA_FILE = DATA_DIR / "profiles.json"
SESSION_DIR = DATA_DIR / "sessions"
SESSION_DIR.mkdir(parents=True, exist_ok=True)


class PowerShellTabManager:
    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        self.root.title(APP_NAME)
        self.root.geometry("900x600")
        self.root.minsize(700, 450)

        self.profiles: list[dict] = []
        self.selected_id: str | None = None
        self.dirty = False
        self.save_job: str | None = None
        self.loading_editor = False

        self._build_ui()
        self._load_profiles()
        self._refresh_list()
        self._schedule_backup()

        self.root.protocol("WM_DELETE_WINDOW", self._on_close)

    def _build_ui(self) -> None:
        self.root.columnconfigure(0, weight=1)
        self.root.rowconfigure(0, weight=1)

        main = ttk.Frame(self.root, padding=12)
        main.grid(row=0, column=0, sticky="nsew")
        main.columnconfigure(1, weight=1)
        main.rowconfigure(1, weight=1)

        sidebar = ttk.Frame(main)
        sidebar.grid(row=0, column=0, rowspan=3, sticky="nsw", padx=(0, 12))
        sidebar.rowconfigure(1, weight=1)

        ttk.Label(sidebar, text="Saved headers").grid(row=0, column=0, sticky="w", pady=(0, 6))

        list_frame = ttk.Frame(sidebar)
        list_frame.grid(row=1, column=0, sticky="ns")
        list_frame.rowconfigure(0, weight=1)

        self.profile_list = tk.Listbox(list_frame, width=26, height=20, exportselection=False)
        self.profile_list.grid(row=0, column=0, sticky="ns")
        self.profile_list.bind("<<ListboxSelect>>", self._on_select)

        scrollbar = ttk.Scrollbar(list_frame, orient="vertical", command=self.profile_list.yview)
        scrollbar.grid(row=0, column=1, sticky="ns")
        self.profile_list.configure(yscrollcommand=scrollbar.set)

        sidebar_buttons = ttk.Frame(sidebar)
        sidebar_buttons.grid(row=2, column=0, sticky="ew", pady=(8, 0))
        ttk.Button(sidebar_buttons, text="New", command=self._new_profile).grid(row=0, column=0, sticky="ew")
        ttk.Button(sidebar_buttons, text="Delete", command=self._delete_profile).grid(row=0, column=1, sticky="ew", padx=(6, 0))

        main.columnconfigure(1, weight=1)
        main.rowconfigure(1, weight=1)

        ttk.Label(main, text="Header name").grid(row=0, column=1, sticky="w")
        self.name_var = tk.StringVar()
        self.name_entry = ttk.Entry(main, textvariable=self.name_var)
        self.name_entry.grid(row=1, column=1, columnspan=2, sticky="ew", pady=(4, 10))
        self.name_entry.bind("<KeyRelease>", self._mark_dirty)

        ttk.Label(main, text="PowerShell commands").grid(row=2, column=1, sticky="w", pady=(4, 4))
        self.editor = tk.Text(main, wrap="none", undo=True, font=("Consolas", 10))
        self.editor.grid(row=3, column=1, sticky="nsew", pady=(0, 10))
        self.editor.bind("<<Modified>>", self._on_text_modified)

        editor_scroll = ttk.Scrollbar(main, orient="vertical", command=self.editor.yview)
        editor_scroll.grid(row=3, column=2, sticky="ns", pady=(0, 10))
        self.editor.configure(yscrollcommand=editor_scroll.set)

        actions = ttk.Frame(main)
        actions.grid(row=4, column=1, columnspan=2, sticky="ew")
        ttk.Button(actions, text="Save now", command=self._save_now).pack(side="left")
        ttk.Button(actions, text="Open in PowerShell", command=self._launch_profile).pack(side="left", padx=8)
        self.status_var = tk.StringVar(value="Ready")
        ttk.Label(actions, textvariable=self.status_var).pack(side="right")

    def _load_profiles(self) -> None:
        if not DATA_FILE.exists():
            self.profiles = []
            return

        try:
            raw = json.loads(DATA_FILE.read_text(encoding="utf-8"))
            if not isinstance(raw, list):
                raise ValueError("The profile file must contain a JSON list.")
            self.profiles = [
                {
                    "id": str(item.get("id") or uuid4()),
                    "name": str(item.get("name") or "Untitled"),
                    "content": str(item.get("content") or ""),
                    "updated_at": str(item.get("updated_at") or ""),
                }
                for item in raw
                if isinstance(item, dict)
            ]
        except (OSError, json.JSONDecodeError, ValueError, TypeError) as exc:
            messagebox.showerror(
                "Could not load saved headers",
                f"The data file could not be read:\n{exc}\n\nThe original file has been left untouched.",
            )
            self.profiles = []

    def _write_data(self, make_backup: bool = True) -> None:
        payload = json.dumps(self.profiles, ensure_ascii=False, indent=2)
        temp_file = DATA_DIR / "profiles.json.tmp"

        if make_backup and DATA_FILE.exists():
            try:
                shutil.copy2(DATA_FILE, DATA_DIR / "profiles.json.bak")
            except OSError:
                pass

        temp_file.write_text(payload, encoding="utf-8")
        temp_file.replace(DATA_FILE)
        self.dirty = False
        self.status_var.set(f"Saved at {datetime.now().strftime('%H:%M:%S')}")

    def _capture_editor(self) -> None:
        if self.selected_id is None:
            return

        profile = self._find_profile(self.selected_id)
        if profile is None:
            return

        name = self.name_var.get().strip()
        profile["name"] = name or "Untitled"
        profile["content"] = self.editor.get("1.0", "end-1c")
        profile["updated_at"] = datetime.now().isoformat(timespec="seconds")

    def _mark_dirty(self, _event=None) -> None:
        if self.loading_editor:
            return
        self.dirty = True
        self.status_var.set("Unsaved changes...")
        if self.save_job is not None:
            self.root.after_cancel(self.save_job)
        self.save_job = self.root.after(AUTOSAVE_DELAY_MS, self._save_now)

    def _on_text_modified(self, _event=None) -> None:
        if self.editor.edit_modified():
            self.editor.edit_modified(False)
            self._mark_dirty()

    def _save_now(self) -> None:
        if self.save_job is not None:
            self.root.after_cancel(self.save_job)
            self.save_job = None

        if self.selected_id is not None:
            self._capture_editor()
            self._refresh_list(keep_selection=True)

        try:
            self._write_data()
        except OSError as exc:
            self.dirty = True
            self.status_var.set("Save failed")
            messagebox.showerror("Save failed", f"Could not save profiles:\n{exc}")

    def _schedule_backup(self) -> None:
        self.root.after(BACKUP_INTERVAL_MS, self._backup_tick)

    def _backup_tick(self) -> None:
        try:
            if self.selected_id is not None:
                self._capture_editor()
            self._write_data(make_backup=True)
        except OSError as exc:
            self.status_var.set("Backup failed")
            messagebox.showerror("Backup failed", f"Automatic backup failed:\n{exc}")
        self._schedule_backup()

    def _find_profile(self, profile_id: str) -> dict | None:
        return next((item for item in self.profiles if item["id"] == profile_id), None)

    def _refresh_list(self, keep_selection: bool = False) -> None:
        selected = self.selected_id if keep_selection else None
        self.profile_list.delete(0, tk.END)
        selected_index = None

        for index, profile in enumerate(self.profiles):
            self.profile_list.insert(tk.END, profile["name"])
            if profile["id"] == selected:
                selected_index = index

        if selected_index is not None:
            self.profile_list.selection_set(selected_index)
            self.profile_list.activate(selected_index)

    def _load_into_editor(self, profile: dict) -> None:
        self.loading_editor = True
        self.selected_id = profile["id"]
        self.name_var.set(profile["name"])
        self.editor.delete("1.0", tk.END)
        self.editor.insert("1.0", profile["content"])
        self.editor.edit_modified(False)
        self.loading_editor = False
        self.dirty = False
        self.status_var.set("Ready")

    def _on_select(self, _event=None) -> None:
        selection = self.profile_list.curselection()
        if not selection:
            return

        new_profile = self.profiles[selection[0]]
        if new_profile["id"] == self.selected_id:
            return

        if self.dirty:
            self._capture_editor()
            try:
                self._write_data()
            except OSError as exc:
                messagebox.showerror("Save failed", str(exc))
                return

        self._load_into_editor(new_profile)

    def _new_profile(self) -> None:
        if self.dirty:
            self._save_now()

        profile = {
            "id": str(uuid4()),
            "name": "New header",
            "content": "",
            "updated_at": datetime.now().isoformat(timespec="seconds"),
        }
        self.profiles.append(profile)
        self._refresh_list()
        index = len(self.profiles) - 1
        self.profile_list.selection_clear(0, tk.END)
        self.profile_list.selection_set(index)
        self.profile_list.activate(index)
        self._load_into_editor(profile)
        self.name_entry.focus_set()
        self.name_entry.selection_range(0, tk.END)
        self.dirty = True
        self._save_now()

    def _delete_profile(self) -> None:
        if self.selected_id is None:
            messagebox.showinfo("Delete header", "Select a header first.")
            return

        profile = self._find_profile(self.selected_id)
        if profile is None:
            return

        if not messagebox.askyesno("Delete header", f"Delete '{profile['name']}'?"):
            return

        self.profiles = [item for item in self.profiles if item["id"] != self.selected_id]
        self.selected_id = None
        self._refresh_list()
        self.name_var.set("")
        self.editor.delete("1.0", tk.END)
        self.dirty = True
        self._save_now()
        self.status_var.set("Header deleted")

    def _launch_profile(self) -> None:
        if self.selected_id is None:
            messagebox.showinfo("Open in PowerShell", "Select a header first.")
            return

        self._save_now()
        profile = self._find_profile(self.selected_id)
        if profile is None:
            return

        powershell = shutil.which("powershell.exe") or shutil.which("pwsh.exe") or shutil.which("pwsh")
        if not powershell:
            messagebox.showerror("PowerShell not found", "Could not find powershell.exe or pwsh on this computer.")
            return

        safe_name = "".join(c if c.isalnum() or c in "-_" else "_" for c in profile["name"])
        script_path = SESSION_DIR / f"{safe_name}_{uuid4().hex[:8]}.ps1"
        try:
            script_path.write_text(profile["content"], encoding="utf-8-sig")
            flags = getattr(subprocess, "CREATE_NEW_CONSOLE", 0)
            subprocess.Popen(
                [powershell, "-NoExit", "-ExecutionPolicy", "Bypass", "-File", str(script_path)],
                creationflags=flags,
            )
            self.status_var.set(f"Opened: {profile['name']}")
        except OSError as exc:
            messagebox.showerror("Could not start PowerShell", str(exc))

    def _on_close(self) -> None:
        if self.dirty:
            self._save_now()
        self.root.destroy()


def main() -> None:
    root = tk.Tk()
    PowerShellTabManager(root)
    root.mainloop()


if __name__ == "__main__":
    main()
