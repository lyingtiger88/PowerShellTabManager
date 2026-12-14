# PTM UI and Integration Design

## Product direction

PowerShell Tab Manager (PTM) is a companion control panel for real PowerShell sessions. It is not a standalone command editor and it does not replace the terminal.

## Host environments

PTM must support both:

1. Windows Terminal hosting Windows PowerShell or PowerShell 7.
2. A standalone elevated Windows PowerShell console (the classic administrator window).

Windows Terminal does not currently expose a public extension API for injecting an arbitrary custom sidebar into its window. Therefore, the first implementation will use a separate PTM companion panel that can be positioned beside the terminal. It must not pretend to be an embedded Windows Terminal extension.

The classic elevated console is also supported through the same companion-panel concept. PTM itself should run at the normal user privilege level where possible. Any privileged command must execute in the already elevated PowerShell session, not by silently elevating PTM.

## Main layout

- Left navigation panel: saved headers, search, create, edit, duplicate, delete, save current session, and run/load actions.
- Main terminal area: remains the actual PowerShell host. PTM must not render a fake terminal or capture command output as if it were the shell.
- Settings area: typography, colors, spacing, and layout dimensions.
- Status area: active session, host type, autosave state, and connection state.

## Adjustable dimensions

The following values must be user-configurable and persisted:

- Sidebar width.
- Header-card width.
- Header-card height.
- Optional per-header size overrides, with global defaults.
- Sidebar item spacing and inner padding.

The sidebar width and each header card's dimensions are separate settings. Resizing the sidebar must not unexpectedly rewrite per-header dimensions.

## Header model

A saved header/profile contains:

- Stable ID
- Display name
- PowerShell content/script
- Optional working directory
- Optional icon/color
- Optional per-item width and height overrides
- Updated timestamp

## Session integration

The application must distinguish between:

- Loading a profile into the active PowerShell session.
- Executing a profile immediately.
- Saving the current profile content.

These actions must be explicit. Selecting an item in the sidebar must not unexpectedly execute commands.

A PowerShell module is the preferred bridge between PTM and the active shell. The bridge must identify the active session and communicate with PTM without blocking the interactive prompt. If a session is not connected, PTM should clearly show that state rather than claiming that a command was sent.

## Persistence and recovery

- Store profiles and UI preferences locally as JSON under the user's AppData directory.
- Save after edits with a short debounce.
- Create a periodic backup every 10 minutes.
- Preserve the previous valid data file if a write fails.

## Initial implementation milestones

1. Replace the old standalone Tkinter editor direction with the companion-panel architecture.
2. Implement the dark PTM panel and persisted layout preferences.
3. Implement the PowerShell session bridge and session registration.
4. Support Windows Terminal and elevated classic PowerShell.
5. Test loading, running, and saving against real sessions before calling the integration complete.

## Important limitation

A companion panel is not a native Windows Terminal tab or injected sidebar. Native embedding would require a supported host extension point that Windows Terminal does not currently provide publicly. The first release prioritizes reliable interaction with real PowerShell sessions over pretending to provide unsupported native embedding.
