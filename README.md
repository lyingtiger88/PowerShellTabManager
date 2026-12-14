# PowerShell Tab Manager (PTM)

PTM is a companion panel for managing saved working setups in real PowerShell sessions.

## Features in this implementation

- WPF companion panel; it does not replace or imitate the terminal.
- Windows Terminal and classic elevated Windows PowerShell support through the same companion panel.
- Create, edit, delete, and search saved headers.
- Explicit **Load into session** and **Run script** actions. Load executes in the current PowerShell scope; Run invokes the script in a child scope.
- Adjustable sidebar width and independent header-card width and height.
- Collapse to a narrow rail and restore it; Ctrl+Shift+Space toggles the panel while PTM has keyboard focus.
- Local JSON storage under the user's LocalAppData folder, with backup recovery.
- PowerShell module registers sessions and receives queued requests at the next prompt. Requests are isolated per registered session.

## Build

Requires Windows 10/11 and the **.NET 10 SDK**.

    dotnet build .\src\PTM\PTM.csproj --configuration Release
    dotnet run --project .\src\PTM\PTM.csproj

## Connect a shell

In each PowerShell session, including an elevated classic console, run:

    Import-Module .\PowerShell\PTM.psm1 -Force

Choose the detected session in PTM, select a profile, then explicitly load or run it. The request is handled at the next PowerShell prompt. PTM itself does not need Administrator privileges.

## Current limitations

- The panel is a separate companion window, not an injected Windows Terminal sidebar. Windows Terminal has no public arbitrary-sidebar extension API.
- The hide shortcut currently works while PTM has keyboard focus; it is not a system-wide hotkey.
- Requests are processed at the next prompt, not while another command is running.
- Session registration currently lasts for the shell session and is not yet automatically cleaned up when the shell exits.
- Real Windows build and integration testing is required before treating the first release as production-ready.
