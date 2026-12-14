# PowerShell Tab Manager (PTM)

PTM is an interactive PowerShell module with two selectable interfaces. It remains a PowerShell module; the graphical window is hosted in-process and is not a separate companion application.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- Windows for the WPF graphical interface
- Terminal/console for the CLI interface
- No .NET SDK or external runtime installation

## Install and run from a clone

    Import-Module .\PowerShell\PTM.psm1 -Force
    ptm

The first run uses the terminal interface by default.

    ptm -CLI       # terminal interface
    ptm -GUI       # WPF graphical interface
    ptm -Config    # choose the default interface

The selected default is stored in %LOCALAPPDATA%\PTM\settings.json. Profiles are stored in %LOCALAPPDATA%\PTM\profiles.json with a backup copy.

## Interfaces

### GUI
- Browse saved command groups in the left pane.
- Create and delete entries.
- Edit the name, working directory, and full multiline PowerShell script.
- Save changes and run the selected script.

### CLI
- Up/Down select; N create; E edit; D delete; L load; R run; Q exit.
- Enter script lines and type .end on a line by itself to finish editing.

## Important boundary

PTM manages saved command groups ("headers"), not native Windows Terminal tabs. PowerShell has no supported public API to inject arbitrary native tabs or sidebars into Windows Terminal. The CLI interface is rendered inside the active terminal. The GUI is a WPF window opened by the module in the same PowerShell process.
