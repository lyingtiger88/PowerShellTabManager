$script:PTMRoot = Join-Path $env:LOCALAPPDATA 'PTM'
$script:PTMDataFile = Join-Path $script:PTMRoot 'profiles.json'
$script:PTMSettingsFile = Join-Path $script:PTMRoot 'settings.json'
. (Join-Path $PSScriptRoot 'PTM.Gui.ps1')
$script:PTMProfiles = @()
$script:PTMSelected = 0

function Initialize-PTMStore {
    if (-not (Test-Path -LiteralPath $script:PTMRoot)) { New-Item -ItemType Directory -Path $script:PTMRoot -Force | Out-Null }
    if (Test-Path -LiteralPath $script:PTMDataFile) {
        try {
            $loaded = Get-Content -LiteralPath $script:PTMDataFile -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            if ($null -ne $loaded) { $script:PTMProfiles = @($loaded) }
        } catch {
            $backup = $script:PTMDataFile + '.bak'
            if (Test-Path -LiteralPath $backup) {
                try { $loaded = Get-Content -LiteralPath $backup -Raw | ConvertFrom-Json -ErrorAction Stop; $script:PTMProfiles = @($loaded); Write-Warning 'PTM restored profiles from backup.' }
                catch { $script:PTMProfiles = @() }
            } else { $script:PTMProfiles = @() }
        }
    }
}

function Save-PTMStore {
    if (-not (Test-Path -LiteralPath $script:PTMRoot)) { New-Item -ItemType Directory -Path $script:PTMRoot -Force | Out-Null }
    $json = ConvertTo-Json -InputObject @($script:PTMProfiles) -Depth 8
    $temp = $script:PTMDataFile + '.tmp'
    if (Test-Path -LiteralPath $script:PTMDataFile) { Copy-Item -LiteralPath $script:PTMDataFile -Destination ($script:PTMDataFile + '.bak') -Force }
    [System.IO.File]::WriteAllText($temp, $json, (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $temp -Destination $script:PTMDataFile -Force
}

function Read-PTMContent {
    param([string[]]$InitialLines = @())
    Write-Host ''
    Write-Host 'Enter PowerShell code. Type .end on a line by itself to finish.' -ForegroundColor Cyan
    foreach ($line in $InitialLines) { Write-Host $line -ForegroundColor DarkGray }
    $lines = New-Object System.Collections.Generic.List[string]
    while ($true) { $line = Read-Host 'code'; if ($line -ceq '.end') { break }; $lines.Add($line) }
    return ,$lines.ToArray()
}

function Edit-PTMProfile {
    param($Profile)
    Clear-Host
    Write-Host 'PTM / Header editor' -ForegroundColor Cyan
    $name = Read-Host ("Header name [{0}]" -f $Profile.Name)
    if (-not [string]::IsNullOrWhiteSpace($name)) { $Profile.Name = $name.Trim() }
    $dir = Read-Host ("Working directory [{0}]" -f $Profile.WorkingDirectory)
    if (-not [string]::IsNullOrWhiteSpace($dir)) { $Profile.WorkingDirectory = $dir.Trim() }
    $oldLines = @()
    if ($Profile.Content) { $oldLines = ([string]$Profile.Content -split "\r?\n") }
    $newLines = Read-PTMContent -InitialLines $oldLines
    if ($newLines.Count -gt 0) { $Profile.Content = ($newLines -join [Environment]::NewLine) }
    elseif ($oldLines.Count -eq 0) { $Profile.Content = '' }
    $Profile.UpdatedAt = (Get-Date).ToString('o')
    Save-PTMStore
}

function New-PTMProfile {
    $profile = [pscustomobject]@{ Id=[guid]::NewGuid().ToString('N'); Name='New header'; Content=''; WorkingDirectory=''; CreatedAt=(Get-Date).ToString('o'); UpdatedAt=(Get-Date).ToString('o') }
    Edit-PTMProfile -Profile $profile
    if (-not [string]::IsNullOrWhiteSpace($profile.Name)) { $script:PTMProfiles += $profile; $script:PTMSelected = $script:PTMProfiles.Count - 1; Save-PTMStore }
}

function Show-PTMHeader {
    param([int]$Index)
    Clear-Host
    Write-Host 'POWER SHELL TAB MANAGER' -ForegroundColor Cyan
    Write-Host ('-' * 58) -ForegroundColor DarkGray
    if ($script:PTMProfiles.Count -eq 0) { Write-Host 'No saved headers. Press N to create one.' -ForegroundColor Yellow; return }
    for ($i=0; $i -lt $script:PTMProfiles.Count; $i++) {
        $p = $script:PTMProfiles[$i]
        if ($i -eq $Index) { Write-Host (' > ' + $p.Name) -ForegroundColor Black -BackgroundColor Cyan }
        else { Write-Host ('   ' + $p.Name) -ForegroundColor Gray }
        if ($p.WorkingDirectory) { Write-Host ('     ' + $p.WorkingDirectory) -ForegroundColor DarkGray }
    }
    Write-Host ('-' * 58) -ForegroundColor DarkGray
    Write-Host ('Selected: ' + $script:PTMProfiles[$Index].Name) -ForegroundColor Yellow
}

function Start-PTM {
    [CmdletBinding()]
    param([ValidateSet('Default','CLI','GUI','Config')][string]$Mode = 'Default')
    if ($Mode -eq 'Config') {
        $choice = Read-Host 'Default interface: [G]UI or [C]LI'
        if ($choice -match '^(g|gui)
    $running = $true
    while ($running) {
        if ($script:PTMProfiles.Count -eq 0) { $script:PTMSelected = 0 }
        elseif ($script:PTMSelected -ge $script:PTMProfiles.Count) { $script:PTMSelected = $script:PTMProfiles.Count - 1 }
        Show-PTMHeader -Index $script:PTMSelected
        Write-Host 'Up/Down Select | N New | E Edit | D Delete | L Load | R Run | Q Exit' -ForegroundColor Green
        Write-Host 'Load: current scope (dot-source) | Run: child scope' -ForegroundColor DarkGray
        $key = [Console]::ReadKey($true)
        switch ($key.Key) {
            'UpArrow' { if ($script:PTMProfiles.Count -gt 0) { $script:PTMSelected = ($script:PTMSelected - 1 + $script:PTMProfiles.Count) % $script:PTMProfiles.Count } }
            'DownArrow' { if ($script:PTMProfiles.Count -gt 0) { $script:PTMSelected = ($script:PTMSelected + 1) % $script:PTMProfiles.Count } }
            'N' { New-PTMProfile }
            'E' { if ($script:PTMProfiles.Count -gt 0) { Edit-PTMProfile -Profile $script:PTMProfiles[$script:PTMSelected] } }
            'D' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    $confirm = Read-Host ("Delete '{0}'? [y/N]" -f $p.Name)
                    if ($confirm -match '^(y|yes)$') {
                        $script:PTMProfiles = @($script:PTMProfiles | Where-Object { $_.Id -ne $p.Id })
                        if ($script:PTMSelected -ge $script:PTMProfiles.Count) { $script:PTMSelected = [Math]::Max(0, $script:PTMProfiles.Count - 1) }
                        Save-PTMStore
                    }
                }
            }
            'L' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    if ($p.WorkingDirectory -and (Test-Path -LiteralPath $p.WorkingDirectory -PathType Container)) { Set-Location -LiteralPath $p.WorkingDirectory }
                    if ($p.Content) { $code = [scriptblock]::Create([string]$p.Content); . $code; Write-Host ''; Write-Host 'Loaded into current PowerShell scope.' -ForegroundColor Green; [void](Read-Host 'Press Enter to return to PTM') }
                }
            }
            'R' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    if ($p.WorkingDirectory -and (Test-Path -LiteralPath $p.WorkingDirectory -PathType Container)) { Set-Location -LiteralPath $p.WorkingDirectory }
                    if ($p.Content) { $code = [scriptblock]::Create([string]$p.Content); & $code; Write-Host ''; Write-Host 'Script finished.' -ForegroundColor Green; [void](Read-Host 'Press Enter to return to PTM') }
                }
            }
            'Q' { $running = $false }
        }
    }
    Clear-Host
}

function Get-PTMProfile {
    [CmdletBinding()]
    param([string]$Name)
    if ($Name) { $script:PTMProfiles | Where-Object { $_.Name -like "*$Name*" } } else { $script:PTMProfiles }
}

Initialize-PTMStore
Set-Alias -Name ptm -Value Start-PTM -Scope Global
Export-ModuleMember -Function Start-PTM, Get-PTMProfile -Alias ptm
) { $Mode = 'GUI' }
        elseif ($choice -match '^(c|cli)
    $running = $true
    while ($running) {
        if ($script:PTMProfiles.Count -eq 0) { $script:PTMSelected = 0 }
        elseif ($script:PTMSelected -ge $script:PTMProfiles.Count) { $script:PTMSelected = $script:PTMProfiles.Count - 1 }
        Show-PTMHeader -Index $script:PTMSelected
        Write-Host 'Up/Down Select | N New | E Edit | D Delete | L Load | R Run | Q Exit' -ForegroundColor Green
        Write-Host 'Load: current scope (dot-source) | Run: child scope' -ForegroundColor DarkGray
        $key = [Console]::ReadKey($true)
        switch ($key.Key) {
            'UpArrow' { if ($script:PTMProfiles.Count -gt 0) { $script:PTMSelected = ($script:PTMSelected - 1 + $script:PTMProfiles.Count) % $script:PTMProfiles.Count } }
            'DownArrow' { if ($script:PTMProfiles.Count -gt 0) { $script:PTMSelected = ($script:PTMSelected + 1) % $script:PTMProfiles.Count } }
            'N' { New-PTMProfile }
            'E' { if ($script:PTMProfiles.Count -gt 0) { Edit-PTMProfile -Profile $script:PTMProfiles[$script:PTMSelected] } }
            'D' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    $confirm = Read-Host ("Delete '{0}'? [y/N]" -f $p.Name)
                    if ($confirm -match '^(y|yes)$') {
                        $script:PTMProfiles = @($script:PTMProfiles | Where-Object { $_.Id -ne $p.Id })
                        if ($script:PTMSelected -ge $script:PTMProfiles.Count) { $script:PTMSelected = [Math]::Max(0, $script:PTMProfiles.Count - 1) }
                        Save-PTMStore
                    }
                }
            }
            'L' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    if ($p.WorkingDirectory -and (Test-Path -LiteralPath $p.WorkingDirectory -PathType Container)) { Set-Location -LiteralPath $p.WorkingDirectory }
                    if ($p.Content) { $code = [scriptblock]::Create([string]$p.Content); . $code; Write-Host ''; Write-Host 'Loaded into current PowerShell scope.' -ForegroundColor Green; [void](Read-Host 'Press Enter to return to PTM') }
                }
            }
            'R' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    if ($p.WorkingDirectory -and (Test-Path -LiteralPath $p.WorkingDirectory -PathType Container)) { Set-Location -LiteralPath $p.WorkingDirectory }
                    if ($p.Content) { $code = [scriptblock]::Create([string]$p.Content); & $code; Write-Host ''; Write-Host 'Script finished.' -ForegroundColor Green; [void](Read-Host 'Press Enter to return to PTM') }
                }
            }
            'Q' { $running = $false }
        }
    }
    Clear-Host
}

function Get-PTMProfile {
    [CmdletBinding()]
    param([string]$Name)
    if ($Name) { $script:PTMProfiles | Where-Object { $_.Name -like "*$Name*" } } else { $script:PTMProfiles }
}

Initialize-PTMStore
Set-Alias -Name ptm -Value Start-PTM -Scope Global
Export-ModuleMember -Function Start-PTM, Get-PTMProfile -Alias ptm
) { $Mode = 'CLI' }
        else { Write-Warning 'No change made.'; return }
        if (-not (Test-Path -LiteralPath $script:PTMRoot)) { New-Item -ItemType Directory -Path $script:PTMRoot -Force | Out-Null }
        [System.IO.File]::WriteAllText($script:PTMSettingsFile, (ConvertTo-Json -InputObject @{ DefaultMode = $Mode }), (New-Object System.Text.UTF8Encoding($false)))
        Write-Host ('PTM default interface set to ' + $Mode) -ForegroundColor Green
        return
    }
    if ($Mode -eq 'Default') {
        if (Test-Path -LiteralPath $script:PTMSettingsFile) {
            try { $settings = Get-Content -LiteralPath $script:PTMSettingsFile -Raw | ConvertFrom-Json; if ($settings.DefaultMode -in @('CLI','GUI')) { $Mode = $settings.DefaultMode } else { $Mode = 'CLI' } }
            catch { $Mode = 'CLI' }
        } else { $Mode = 'CLI' }
    }
    if ($Mode -eq 'GUI') { Show-PTMGui; return }
    if (-not [Environment]::UserInteractive) { throw 'PTM requires an interactive terminal.' }
    $running = $true
    while ($running) {
        if ($script:PTMProfiles.Count -eq 0) { $script:PTMSelected = 0 }
        elseif ($script:PTMSelected -ge $script:PTMProfiles.Count) { $script:PTMSelected = $script:PTMProfiles.Count - 1 }
        Show-PTMHeader -Index $script:PTMSelected
        Write-Host 'Up/Down Select | N New | E Edit | D Delete | L Load | R Run | Q Exit' -ForegroundColor Green
        Write-Host 'Load: current scope (dot-source) | Run: child scope' -ForegroundColor DarkGray
        $key = [Console]::ReadKey($true)
        switch ($key.Key) {
            'UpArrow' { if ($script:PTMProfiles.Count -gt 0) { $script:PTMSelected = ($script:PTMSelected - 1 + $script:PTMProfiles.Count) % $script:PTMProfiles.Count } }
            'DownArrow' { if ($script:PTMProfiles.Count -gt 0) { $script:PTMSelected = ($script:PTMSelected + 1) % $script:PTMProfiles.Count } }
            'N' { New-PTMProfile }
            'E' { if ($script:PTMProfiles.Count -gt 0) { Edit-PTMProfile -Profile $script:PTMProfiles[$script:PTMSelected] } }
            'D' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    $confirm = Read-Host ("Delete '{0}'? [y/N]" -f $p.Name)
                    if ($confirm -match '^(y|yes)$') {
                        $script:PTMProfiles = @($script:PTMProfiles | Where-Object { $_.Id -ne $p.Id })
                        if ($script:PTMSelected -ge $script:PTMProfiles.Count) { $script:PTMSelected = [Math]::Max(0, $script:PTMProfiles.Count - 1) }
                        Save-PTMStore
                    }
                }
            }
            'L' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    if ($p.WorkingDirectory -and (Test-Path -LiteralPath $p.WorkingDirectory -PathType Container)) { Set-Location -LiteralPath $p.WorkingDirectory }
                    if ($p.Content) { $code = [scriptblock]::Create([string]$p.Content); . $code; Write-Host ''; Write-Host 'Loaded into current PowerShell scope.' -ForegroundColor Green; [void](Read-Host 'Press Enter to return to PTM') }
                }
            }
            'R' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $p = $script:PTMProfiles[$script:PTMSelected]
                    if ($p.WorkingDirectory -and (Test-Path -LiteralPath $p.WorkingDirectory -PathType Container)) { Set-Location -LiteralPath $p.WorkingDirectory }
                    if ($p.Content) { $code = [scriptblock]::Create([string]$p.Content); & $code; Write-Host ''; Write-Host 'Script finished.' -ForegroundColor Green; [void](Read-Host 'Press Enter to return to PTM') }
                }
            }
            'Q' { $running = $false }
        }
    }
    Clear-Host
}

function Get-PTMProfile {
    [CmdletBinding()]
    param([string]$Name)
    if ($Name) { $script:PTMProfiles | Where-Object { $_.Name -like "*$Name*" } } else { $script:PTMProfiles }
}

Initialize-PTMStore
Set-Alias -Name ptm -Value Start-PTM -Scope Global
Export-ModuleMember -Function Start-PTM, Get-PTMProfile -Alias ptm
