# PowerShell Tab Manager (PTM)

PTM is an **interactive PowerShell module**. It runs in the current terminal and does not launch a standalone application or another window.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- Windows Terminal or classic PowerShell console
- No .NET SDK, WPF, or external runtime

## Run from a clone

    Import-Module .\PowerShell\PTM.psm1 -Force
    ptm

Keys: Up/Down select; N create; E edit; D delete; L load into the current PowerShell scope; R run in a child scope; Q exit.

When editing code, enter one line at a time and type .end on a line by itself to finish. Profiles are automatically saved to %LOCALAPPDATA%\PTM\profiles.json with a backup copy.

## Load automatically

Add this to your PowerShell profile:

    Import-Module 'C:\Path\To\PowerShellTabManager\PowerShell\PTM.psm1'

Then run ptm when needed.

## Important boundary

PTM manages saved command groups ("headers"), not native Windows Terminal tabs. PowerShell has no supported public API to inject arbitrary native tabs or sidebars into Windows Terminal. PTM's interactive menu is rendered inside the active terminal.
