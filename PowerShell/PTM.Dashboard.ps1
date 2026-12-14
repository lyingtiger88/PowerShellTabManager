# PTM Dashboard - hosted in a Windows Terminal pane.
$ErrorActionPreference = 'Stop'
$root = Join-Path $env:LOCALAPPDATA 'PTM'
$tabsFile = Join-Path $root 'tabs.json'
$layoutsFile = Join-Path $root 'layouts.json'
$esc = [char]27

if (-not (Test-Path -LiteralPath $root)) {
    New-Item -ItemType Directory -Path $root -Force | Out-Null
}

function Read-PTMJson {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    try {
        $value = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
        if ($null -eq $value) { return @() }
        return @($value)
    } catch {
        Write-Host ("Cannot read {0}: {1}" -f $Path, $_.Exception.Message) -ForegroundColor Red
        return @()
    }
}

function Write-PTMJson {
    param([string]$Path, [object]$Value)
    $tmp = $Path + '.tmp'
    $backup = $Path + '.bak'
    $json = ConvertTo-Json -InputObject @($Value) -Depth 8
    if (Test-Path -LiteralPath $Path) { Copy-Item -LiteralPath $Path -Destination $backup -Force }
    [System.IO.File]::WriteAllText($tmp, $json, (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $tmp -Destination $Path -Force
}

function Quote-WTArgument {
    param([string]$Value)
    if ($Value -notmatch '[\s"]') { return $Value }
    return '"' + ($Value -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
}

function Start-PTMTab {
    param($Tab)
    $wt = (Get-Command wt.exe -ErrorAction Stop).Source
    $args = @('-w','0','new-tab','--title',[string]$Tab.Name,'--tabColor',[string]$Tab.Color,'--suppressApplicationTitle')
    if (-not [string]::IsNullOrWhiteSpace([string]$Tab.Directory)) {
        if (-not (Test-Path -LiteralPath $Tab.Directory -PathType Container)) {
            throw ("Directory does not exist: {0}" -f $Tab.Directory)
        }
        $args += @('-d',[string]$Tab.Directory)
    }
    $line = ($args | ForEach-Object { Quote-WTArgument ([string]$_) }) -join ' '
    Start-Process -FilePath $wt -ArgumentList $line | Out-Null
}

function New-PTMTabRecord {
    $name = Read-Host 'Tab name'
    if ([string]::IsNullOrWhiteSpace($name)) { return $null }
    $directory = Read-Host 'Starting directory (blank = default)'
    if ([string]::IsNullOrWhiteSpace($directory)) { $directory = '' }
    elseif (-not (Test-Path -LiteralPath $directory -PathType Container)) {
        Write-Host 'That directory does not exist.' -ForegroundColor Red
        [void](Read-Host 'Press Enter')
        return $null
    }
    $color = Read-Host 'Tab color hex [#168BFF]'
    if ([string]::IsNullOrWhiteSpace($color)) { $color = '#168BFF' }
    if ($color -notmatch '^#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6})$') {
        Write-Host 'Invalid color. Use #RGB or #RRGGBB.' -ForegroundColor Red
        [void](Read-Host 'Press Enter')
        return $null
    }
    return [pscustomobject]@{
        Id = [guid]::NewGuid().ToString('N')
        Name = $name.Trim()
        Directory = $directory
        Color = $color
        CreatedAt = (Get-Date).ToString('o')
    }
}

function Show-PTMDashboard {
    param([object[]]$Tabs, [object[]]$Layouts, [int]$Selected)
    Clear-Host
    Write-Host ''
    Write-Host '  ____  _____ __  __' -ForegroundColor Cyan
    Write-Host ' |  _ \|_   _|  \/  |' -ForegroundColor Cyan
    Write-Host ' | |_) | | | | |\/| |' -ForegroundColor Cyan
    Write-Host ' |  __/  | | | |  | |' -ForegroundColor Cyan
    Write-Host ' |_|     |_| |_|  |_|  POWER SHELL TAB MANAGER' -ForegroundColor Cyan
    Write-Host '  Manage Windows Terminal tabs from this pane' -ForegroundColor DarkGray
    Write-Host ('  ' + ('─' * 74)) -ForegroundColor DarkGray
    Write-Host ('  PTM-managed tabs: {0}     Saved layouts: {1}' -f $Tabs.Count, $Layouts.Count) -ForegroundColor White
    Write-Host ''
    Write-Host '  MANAGED TAB PROFILES' -ForegroundColor Cyan
    Write-Host '  These are tabs launched by PTM; Windows Terminal does not expose a public API' -ForegroundColor DarkGray
    Write-Host '  for enumerating or controlling every arbitrary tab in an existing window.' -ForegroundColor DarkGray
    Write-Host ''
    if ($Tabs.Count -eq 0) {
        Write-Host '  No tab profiles yet. Press N to create your first tab.' -ForegroundColor Yellow
    } else {
        for ($i=0; $i -lt $Tabs.Count; $i++) {
            $tab = $Tabs[$i]
            $marker = if ($i -eq $Selected) { ' > ' } else { '   ' }
            $color = if ($i -eq $Selected) { 'Cyan' } else { 'Gray' }
            Write-Host ($marker + ('[{0}] {1,-24} {2}' -f ($i+1),$tab.Name,$tab.Color)) -ForegroundColor $color
            if ($tab.Directory) { Write-Host ('       ' + $tab.Directory) -ForegroundColor DarkGray }
        }
    }
    Write-Host ''
    Write-Host ('  ' + ('─' * 74)) -ForegroundColor DarkGray
    Write-Host '  [N] New tab  [O] Open selected  [S] Save layout  [L] Load layout' -ForegroundColor Green
    Write-Host '  [E] Edit profile  [D] Delete profile  [Q] Exit dashboard' -ForegroundColor Green
    Write-Host ''
    Write-Host '  Note: closing/focusing arbitrary existing tabs is not exposed by wt.exe CLI.' -ForegroundColor DarkYellow
    Write-Host '  PTM does not pretend its saved profile list is a live inventory of every tab.' -ForegroundColor DarkGray
}

$tabs = @(Read-PTMJson -Path $tabsFile)
$layouts = @(Read-PTMJson -Path $layoutsFile)
$selected = 0
$running = $true

while ($running) {
    if ($tabs.Count -eq 0) { $selected = 0 }
    elseif ($selected -ge $tabs.Count) { $selected = $tabs.Count - 1 }
    Show-PTMDashboard -Tabs $tabs -Layouts $layouts -Selected $selected
    $key = [Console]::ReadKey($true)
    switch ($key.Key) {
        'UpArrow' { if ($tabs.Count -gt 0) { $selected = ($selected - 1 + $tabs.Count) % $tabs.Count } }
        'DownArrow' { if ($tabs.Count -gt 0) { $selected = ($selected + 1) % $tabs.Count } }
        'N' {
            $tab = New-PTMTabRecord
            if ($null -ne $tab) {
                try {
                    Start-PTMTab -Tab $tab
                    $tabs += $tab
                    Write-PTMJson -Path $tabsFile -Value $tabs
                } catch {
                    Write-Host ("Could not create tab: {0}" -f $_.Exception.Message) -ForegroundColor Red
                    [void](Read-Host 'Press Enter')
                }
            }
        }
        'O' {
            if ($tabs.Count -gt 0) {
                try { Start-PTMTab -Tab $tabs[$selected] }
                catch {
                    Write-Host ("Could not open tab: {0}" -f $_.Exception.Message) -ForegroundColor Red
                    [void](Read-Host 'Press Enter')
                }
            }
        }
        'S' {
            if ($tabs.Count -eq 0) {
                Write-Host 'There are no PTM tab profiles to save.' -ForegroundColor Yellow
                [void](Read-Host 'Press Enter')
            } else {
                $layoutName = Read-Host 'Layout name'
                if (-not [string]::IsNullOrWhiteSpace($layoutName)) {
                    $layouts = @($layouts | Where-Object { $_.Name -ne $layoutName })
                    $layouts += [pscustomobject]@{
                        Id = [guid]::NewGuid().ToString('N')
                        Name = $layoutName.Trim()
                        Tabs = @($tabs | ForEach-Object {
                            [pscustomobject]@{ Name=$_.Name; Directory=$_.Directory; Color=$_.Color }
                        })
                        SavedAt = (Get-Date).ToString('o')
                    }
                    Write-PTMJson -Path $layoutsFile -Value $layouts
                }
            }
        }
        'L' {
            if ($layouts.Count -eq 0) {
                Write-Host 'No saved layouts.' -ForegroundColor Yellow
                [void](Read-Host 'Press Enter')
            } else {
                Clear-Host
                Write-Host 'SAVED LAYOUTS' -ForegroundColor Cyan
                for ($i=0; $i -lt $layouts.Count; $i++) {
                    Write-Host ('  [{0}] {1} ({2} tabs)' -f ($i+1),$layouts[$i].Name,@($layouts[$i].Tabs).Count)
                }
                $choice = Read-Host 'Layout number'
                $index = -1
                if ([int]::TryParse($choice,[ref]$index) -and $index -ge 1 -and $index -le $layouts.Count) {
                    $layout = $layouts[$index-1]
                    $confirm = Read-Host ("Open {0} tabs from '{1}'? [y/N]" -f @($layout.Tabs).Count,$layout.Name)
                    if ($confirm -match '^(y|yes)$') {
                        foreach ($item in @($layout.Tabs)) {
                            $tab = [pscustomobject]@{
                                Id = [guid]::NewGuid().ToString('N')
                                Name = [string]$item.Name
                                Directory = [string]$item.Directory
                                Color = [string]$item.Color
                                CreatedAt = (Get-Date).ToString('o')
                            }
                            try {
                                Start-PTMTab -Tab $tab
                                $tabs += $tab
                            } catch {
                                Write-Host ("Could not restore {0}: {1}" -f $tab.Name,$_.Exception.Message) -ForegroundColor Red
                            }
                        }
                        Write-PTMJson -Path $tabsFile -Value $tabs
                    }
                }
            }
        }
        'E' {
            if ($tabs.Count -gt 0) {
                $item = $tabs[$selected]
                $name = Read-Host ("Tab name [{0}]" -f $item.Name)
                if (-not [string]::IsNullOrWhiteSpace($name)) { $item.Name = $name.Trim() }
                $directory = Read-Host ("Directory [{0}]" -f $item.Directory)
                if (-not [string]::IsNullOrWhiteSpace($directory)) {
                    if (Test-Path -LiteralPath $directory -PathType Container) { $item.Directory = $directory }
                    else { Write-Host 'Directory not found; unchanged.' -ForegroundColor Yellow; [void](Read-Host 'Press Enter') }
                }
                $color = Read-Host ("Color [{0}]" -f $item.Color)
                if (-not [string]::IsNullOrWhiteSpace($color)) {
                    if ($color -match '^#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6})$') { $item.Color = $color }
                    else { Write-Host 'Invalid color; unchanged.' -ForegroundColor Yellow; [void](Read-Host 'Press Enter') }
                }
                Write-PTMJson -Path $tabsFile -Value $tabs
            }
        }
        'D' {
            if ($tabs.Count -gt 0) {
                $item = $tabs[$selected]
                $confirm = Read-Host ("Remove '{0}' from PTM profiles? This does not close a terminal tab. [y/N]" -f $item.Name)
                if ($confirm -match '^(y|yes)$') {
                    $tabs = @($tabs | Where-Object { $_.Id -ne $item.Id })
                    $selected = [Math]::Max(0,[Math]::Min($selected,$tabs.Count-1))
                    Write-PTMJson -Path $tabsFile -Value $tabs
                }
            }
        }
        'Q' { $running = $false }
        'Escape' { $running = $false }
    }
}
Clear-Host
Write-Host 'PTM dashboard closed. Your PowerShell pane is still available.' -ForegroundColor Cyan
