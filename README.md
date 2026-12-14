# PowerShell Tab Manager (PTM)

PTM is a companion panel for managing saved working setups in real PowerShell sessions.

## First implementation

- WPF companion panel; it does not replace or fake the terminal.
- Windows Terminal and classic elevated Windows PowerShell support through the same companion panel.
- Create, edit, delete, and search saved headers.
- Explicit Load into session and Run script actions.
- Adjustable sidebar width and header-card width and height.
- Collapse to a narrow rail; Ctrl+Shift+Space toggles it while PTM is focused.
- Local JSON storage under the user's LocalAppData folder with backup copies.
- PowerShell module registers sessions and receives queued requests at the next prompt. Requests are isolated per registered session.

## Build

Requires Windows 10/11 and .NET 8 SDK.

    dotnet build .\src\PTM\PTM.csproj
    dotnet run --project .\src\PTM\PTM.csproj

## Connect a shell

In each PowerShell session, including an elevated classic console, run:

    Import-Module .\PowerShell\PTM.psm1 -Force

Choose the detected session in PTM, select a profile, then explicitly load or run it. The request is handled at the next PowerShell prompt. PTM itself does not need Administrator privileges.

## Current limitations

- The panel is a separate companion window, not an injected Windows Terminal sidebar. Windows Terminal has no public arbitrary-sidebar extension API.
- The hide shortcut currently works while PTM has keyboard focus.
- Requests are processed at the next prompt, not while another command is running.
- This is an initial implementation and still requires Windows build and real-session integration testing.
