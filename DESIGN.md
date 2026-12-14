# PTM Design

PTM is an in-process PowerShell module. It has no standalone WPF app, companion process, or file-queue bridge.

The ptm command opens a keyboard-driven terminal menu. Arrow keys select saved command groups. N/E/D create, edit, and delete. L dot-sources code into the current PowerShell scope. R invokes it in a child scope. Q returns to the original prompt.

Profiles are JSON in %LOCALAPPDATA%\PTM\profiles.json. Before replacement, the previous file is copied to profiles.json.bak. Writes use a temporary file followed by a move.

The module targets Windows PowerShell 5.1 and PowerShell 7+ and avoids WPF and .NET SDK dependencies.

PTM manages saved command groups, not native terminal tabs. Arbitrary custom UI cannot be injected into Windows Terminal through a public PowerShell extension API.
