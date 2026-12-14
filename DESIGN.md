# PTM Design

PTM is a PowerShell module that launches a terminal dashboard inside the current Windows Terminal window.

## Architecture

- Core module: profile lifecycle, JSON persistence, backup handling, command-group execution, and Windows Terminal orchestration.
- Dashboard: `PowerShell/PTM.Dashboard.ps1`, hosted in a right-side Windows Terminal split pane.
- Original console: the PowerShell pane from which `ptm` was invoked remains on the left.
- Tab creation: uses the documented `wt.exe new-tab` command with title, tab color, and starting directory.
- Dashboard pane: uses the documented `wt.exe split-pane` command with title PTM and a blue tab accent.
- Shared data: `%LOCALAPPDATA%\PTM\tabs.json`, `layouts.json`, and the existing `profiles.json`.

## Commands

- `ptm`: launch the Dashboard by default.
- `ptm -Dashboard`: explicitly launch the split-pane dashboard.
- `ptm -CLI`: launch the legacy keyboard-driven command-group menu.
- `ptm -Config`: select Dashboard or CLI as the default.

## Dashboard workflow

- N creates a PTM tab profile and opens a Windows Terminal tab.
- O opens the selected profile as another tab.
- E edits its title, starting directory, and color.
- S saves the PTM profile list as a named layout.
- L restores a layout by opening its tab profiles.
- D removes a profile record only; it does not close an existing terminal tab.
- Q exits the dashboard pane.

## Compatibility and limitations

The dashboard requires Windows Terminal and the `wt.exe` app execution alias. The legacy CLI continues to work in an interactive PowerShell console.

Windows Terminal documents commands for creating tabs and panes, setting initial titles and tab colors, and focusing a tab by numeric index. It does not expose a supported public CLI/API for enumerating all arbitrary tabs or addressing a tab by a PTM-owned stable ID. PTM therefore tracks tab profiles it creates, not a guaranteed live inventory of every open terminal tab. Arbitrary close/focus operations are intentionally not simulated with fragile keyboard injection.
