# PTM Design

PTM is an in-process PowerShell module with two user interfaces over one shared profile store.

## Architecture

- Core module: profile lifecycle, JSON persistence, backup handling, and script execution.
- CLI: keyboard-driven terminal interface.
- GUI: WPF window loaded by the module in the current PowerShell process; no companion executable or IPC bridge.
- Shared storage: %LOCALAPPDATA%\PTM\profiles.json and profiles.json.bak.
- Interface preference: %LOCALAPPDATA%\PTM\settings.json.

## Commands

- ptm: launch the configured default interface (CLI by default).
- ptm -CLI: launch terminal interface.
- ptm -GUI: launch WPF interface.
- ptm -Config: select and persist the default interface.

The GUI supports selecting, creating, editing, saving, deleting, and running saved command groups. The CLI retains keyboard navigation and its create/edit/delete/load/run workflow.

## Compatibility

The CLI targets Windows PowerShell 5.1 and PowerShell 7+. WPF is Windows-only and requires the Windows .NET desktop components available to the PowerShell host. PTM remains a module, not a standalone application.

## Scope boundary

PTM manages saved command groups, not native Windows Terminal tabs. There is no supported public PowerShell extension API for injecting arbitrary native tabs or sidebars into Windows Terminal.
