# PowerShell Tab Manager (PTM)

PTM is a PowerShell module for managing Windows Terminal workspaces from a dashboard hosted in a split pane of the current terminal window.

## Requirements

- Windows 10/11 with Windows Terminal
- Windows PowerShell 5.1 or PowerShell 7+
- Windows Terminal's `wt.exe` app execution alias enabled

## Run

    Import-Module .\PowerShell\PTM.psm1 -Force
    ptm

PTM opens a dashboard in a right-side split pane of the current Windows Terminal tab. The original PowerShell pane remains available on the left. The dashboard pane is titled **PTM** and uses a blue tab accent.

You can also run:

    ptm -Dashboard
    ptm -CLI
    ptm -Config

The default interface is Dashboard. Use `ptm -Config` to switch the default between Dashboard and the legacy terminal menu.

## Dashboard controls

- Up / Down: select a PTM tab profile
- N: create a tab profile and open a new Windows Terminal tab
- O: open the selected profile as a new tab
- E: edit the selected profile's name, starting directory, and tab color
- D: remove a profile from PTM's list (does not close an already-open terminal tab)
- S: save the current PTM profile list as a layout
- L: restore a saved layout by opening its tabs
- Q: close the dashboard pane and return to the PowerShell pane

## Storage

- Existing command-group profiles: `%LOCALAPPDATA%\PTM\profiles.json`
- PTM tab profiles: `%LOCALAPPDATA%\PTM\tabs.json`
- Saved layouts: `%LOCALAPPDATA%\PTM\layouts.json`
- Settings: `%LOCALAPPDATA%\PTM\settings.json`

JSON stores use a temporary file and a backup copy before replacement.

## Windows Terminal API boundary

PTM uses the documented `wt.exe` command line to create tabs, set their initial title and color, and create the dashboard split pane. Windows Terminal does not expose a supported public CLI/API for enumerating every arbitrary existing tab or reliably closing/focusing an arbitrary tab by PTM profile ID. Therefore the dashboard labels its list **PTM-managed tab profiles**; it does not claim to be a live inventory of every tab. Deleting a profile does not close the corresponding terminal tab.
