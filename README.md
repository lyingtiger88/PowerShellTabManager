# PowerShell Tab Manager (PTM)

PTM is a PowerShell module that provides an interactive command-group manager directly inside the current PowerShell / Windows Terminal tab.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- An interactive terminal
- No .NET SDK or external runtime installation

## Run

    Import-Module .\PowerShell\PTM.psm1 -Force
    ptm

PTM runs in the current terminal tab, changes that tab's title to **PTM**, and does not open a separate application window.

## Keyboard controls

- Up / Down: select a saved command group
- N: create a command group
- E: edit the selected group
- D: delete the selected group
- L: execute the selected group in the current PowerShell scope
- R: run the selected group
- Q: exit PTM and return to the PowerShell prompt

You can also run `ptm -CLI`. The `ptm -Config` command writes the terminal-only default setting.

## Storage

- Profiles: `%LOCALAPPDATA%\PTM\profiles.json`
- Settings: `%LOCALAPPDATA%\PTM\settings.json`
- A backup copy of the profiles file is maintained as `profiles.json.bak`.

PTM manages saved PowerShell command groups ("headers"). It does not create or inject native Windows Terminal tabs.
