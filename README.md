# PowerShell Tab Manager (PTM)

**A lightweight companion panel for organizing and restoring real PowerShell working sessions.**

## Project origin

PTM started as a way to save useful PowerShell commands, paths, variables, and working setups. Repeated power outages made the problem more painful: a sudden shutdown could wipe out a prepared working environment. PTM is being built to make those setups easy to preserve and restore.

## Product direction

PTM is not intended to be a separate command editor or a replacement terminal. It is a companion panel that works alongside:

- Windows Terminal running Windows PowerShell or PowerShell 7.
- The classic standalone Windows PowerShell console, including elevated Administrator sessions.

Windows Terminal does not currently provide a public API for injecting an arbitrary custom sidebar into its window. The first release will therefore use a separate companion panel positioned beside the real terminal. The terminal remains the real shell; PTM must not display a fake terminal.

## Planned features

- Sidebar with searchable saved headers/profiles.
- Create, rename, edit, duplicate, delete, load, and run profiles.
- Explicit actions for loading content versus executing commands.
- PowerShell module for communicating with the active session.
- Support for ordinary and elevated PowerShell sessions.
- Adjustable sidebar width.
- Adjustable width and height for each header item, with global defaults and optional per-item overrides.
- Font, font size, colors, spacing, and appearance settings.
- Immediate/debounced autosave and a 10-minute backup cycle.
- Local JSON storage under the user's AppData directory.

## Current status

The repository contains an initial Tkinter prototype. That prototype is not the target product: it behaves like a standalone command editor and does not integrate with the active PowerShell session. It will be replaced by the companion-panel architecture described in [DESIGN.md](DESIGN.md).

## Design principles

- Keep the interface small and practical.
- Never pretend a command was loaded or executed unless the active PowerShell session confirms the connection/action.
- Do not silently run commands when a profile is merely selected.
- Keep PTM at normal user privilege where possible; elevated work should happen in the already elevated PowerShell session.

## Documentation

- [UI and integration design](DESIGN.md)
