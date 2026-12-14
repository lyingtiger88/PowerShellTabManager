$script:PTMRoot = Join-Path $env:LOCALAPPDATA 'PTM'
$script:PTMDataFile = Join-Path $script:PTMRoot 'profiles.json'
$script:PTMSettingsFile = Join-Path $script:PTMRoot 'settings.json'
$script:PTMProfiles = @()
$script:PTMSelected = 0

function Initialize-PTMStore {
    if (-not (Test-Path -LiteralPath $script:PTMRoot)) {
        New-Item -ItemType Directory -Path $script:PTMRoot -Force | Out-Null
    }
    if (Test-Path -LiteralPath $script:PTMDataFile) {
        try {
            $loaded = Get-Content -LiteralPath $script:PTMDataFile -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            if ($null -ne $loaded) { $script:PTMProfiles = @($loaded) }
        } catch {
            $backup = $script:PTMDataFile + '.bak'
            if (Test-Path -LiteralPath $backup) {
                try {
                    $loaded = Get-Content -LiteralPath $backup -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                    $script:PTMProfiles = @($loaded)
                    Write-Warning 'PTM restored profiles from backup.'
                } catch {
                    throw "PTM data and backup are unreadable. Original error: $($_.Exception.Message)"
                }
            } else {
                throw "PTM data file is unreadable and no backup exists. Original error: $($_.Exception.Message)"
            }
        }
    }
}

function Save-PTMStore {
    if (-not (Test-Path -LiteralPath $script:PTMRoot)) {
        New-Item -ItemType Directory -Path $script:PTMRoot -Force | Out-Null
    }
    $json = ConvertTo-Json -InputObject @($script:PTMProfiles) -Depth 8
    $temp = $script:PTMDataFile + '.tmp'
    if (Test-Path -LiteralPath $script:PTMDataFile) {
        Copy-Item -LiteralPath $script:PTMDataFile -Destination ($script:PTMDataFile + '.bak') -Force
    }
    [System.IO.File]::WriteAllText($temp, $json, (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $temp -Destination $script:PTMDataFile -Force
}

function Read-PTMContent {
    param([string]$InitialContent = '')
    Write-Host ''
    Write-Host 'Enter PowerShell code. Type .end on a line by itself to finish.' -ForegroundColor Cyan
    if (-not [string]::IsNullOrEmpty($InitialContent)) {
        Write-Host 'Existing content is shown below. Re-enter it to replace, or type .end immediately to keep it.' -ForegroundColor DarkGray
        Write-Host $InitialContent -ForegroundColor DarkGray
    }
    $lines = New-Object System.Collections.Generic.List[string]
    while ($true) {
        $line = Read-Host 'code'
        if ($line -ceq '.end') { break }
        $lines.Add($line)
    }
    if ($lines.Count -eq 0 -and -not [string]::IsNullOrEmpty($InitialContent)) { return $InitialContent }
    return ($lines -join [Environment]::NewLine)
}

function Edit-PTMProfile {
    param($Profile)
    Clear-Host
    Write-Host 'PTM / Header editor' -ForegroundColor Cyan
    $name = Read-Host ("Header name [{0}]" -f $Profile.Name)
    if (-not [string]::IsNullOrWhiteSpace($name)) { $Profile.Name = $name.Trim() }
    $dir = Read-Host ("Working directory [{0}]" -f $Profile.WorkingDirectory)
    if (-not [string]::IsNullOrWhiteSpace($dir)) { $Profile.WorkingDirectory = $dir.Trim() }
    $Profile.Content = Read-PTMContent -InitialContent ([string]$Profile.Content)
    $Profile.UpdatedAt = (Get-Date).ToString('o')
    Save-PTMStore
}

function New-PTMProfile {
    $profile = [pscustomobject]@{
        Id = [guid]::NewGuid().ToString('N')
        Name = 'New header'
        Content = ''
        WorkingDirectory = ''
        CreatedAt = (Get-Date).ToString('o')
        UpdatedAt = (Get-Date).ToString('o')
    }
    Edit-PTMProfile -Profile $profile
    if (-not [string]::IsNullOrWhiteSpace($profile.Name)) {
        $script:PTMProfiles += $profile
        $script:PTMSelected = $script:PTMProfiles.Count - 1
        Save-PTMStore
    }
}

function Show-PTMHeader {
    param([int]$Index)
    Clear-Host
    Write-Host 'POWER SHELL TAB MANAGER' -ForegroundColor Cyan
    Write-Host ('-' * 58) -ForegroundColor DarkGray
    if ($script:PTMProfiles.Count -eq 0) {
        Write-Host 'No saved headers. Press N to create one.' -ForegroundColor Yellow
        return
    }
    for ($i = 0; $i -lt $script:PTMProfiles.Count; $i++) {
        $item = $script:PTMProfiles[$i]
        if ($i -eq $Index) {
            Write-Host (' > ' + $item.Name) -ForegroundColor Black -BackgroundColor Cyan
        } else {
            Write-Host ('   ' + $item.Name) -ForegroundColor Gray
        }
        if ($item.WorkingDirectory) { Write-Host ('     ' + $item.WorkingDirectory) -ForegroundColor DarkGray }
    }
    Write-Host ('-' * 58) -ForegroundColor DarkGray
    Write-Host ('Selected: ' + $script:PTMProfiles[$Index].Name) -ForegroundColor Yellow
}

function Invoke-PTMProfile {
    param(
        [Parameter(Mandatory = $true)]$Profile,
        [switch]$Load
    )
    if ($Profile.WorkingDirectory) {
        if (Test-Path -LiteralPath $Profile.WorkingDirectory -PathType Container) {
            Set-Location -LiteralPath $Profile.WorkingDirectory
        } else {
            Write-Warning ("Working directory does not exist: {0}" -f $Profile.WorkingDirectory)
            return
        }
    }
    if ([string]::IsNullOrWhiteSpace([string]$Profile.Content)) {
        Write-Warning 'This header has no commands.'
        return
    }
    try {
        $code = [scriptblock]::Create([string]$Profile.Content)
        if ($Load) {
            & $code
            Write-Host 'Commands executed. Note: PowerShell function scope prevents this command from importing definitions into the caller scope.' -ForegroundColor Yellow
        } else {
            & $code
            Write-Host 'Script finished.' -ForegroundColor Green
        }
    } catch {
        Write-Host ("Execution error: {0}" -f $_.Exception.Message) -ForegroundColor Red
    }
    [void](Read-Host 'Press Enter to return to PTM')
}

function Quote-PTMArgument {
    param([string]$Value)
    if ($Value -notmatch '[\s"]') { return $Value }
    return '"' + ($Value -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
}

function Start-PTMDashboard {
    if (-not $env:WT_SESSION) {
        throw 'PTM Dashboard must be launched from Windows Terminal. Open Windows Terminal, import PTM, then run ptm.'
    }
    $wtCommand = Get-Command wt.exe -ErrorAction SilentlyContinue
    if (-not $wtCommand) { throw 'wt.exe was not found. Enable the Windows Terminal app execution alias.' }

    $dashboard = Join-Path $PSScriptRoot 'PTM.Dashboard.ps1'
    if (-not (Test-Path -LiteralPath $dashboard)) { throw "PTM dashboard script is missing: $dashboard" }

    $shell = (Get-Process -Id $PID).Path
    if ([string]::IsNullOrWhiteSpace($shell)) {
        if ($PSVersionTable.PSEdition -eq 'Core') { $shell = 'pwsh.exe' }
        else { $shell = 'powershell.exe' }
    }

    $arguments = @(
        '-w','0','split-pane','-V','-s','0.62',
        '--title','PTM','--tabColor','#168BFF','--suppressApplicationTitle',
        $shell,'-NoLogo','-NoProfile','-ExecutionPolicy','Bypass','-File',$dashboard
    )
    $argumentLine = ($arguments | ForEach-Object { Quote-PTMArgument ([string]$_) }) -join ' '
    Start-Process -FilePath $wtCommand.Source -ArgumentList $argumentLine | Out-Null
}

function Start-PTM {
    [CmdletBinding()]
    param(
        [ValidateSet('Default','Dashboard','GUI','CLI','Config')]
        [string]$Mode = 'Default',
        [switch]$Dashboard,
        [switch]$GUI,
        [switch]$CLI,
        [switch]$Config
    )

    $selectedSwitches = @(
        if ($Dashboard -or $GUI) { 'Dashboard' }
        if ($CLI) { 'CLI' }
        if ($Config) { 'Config' }
    )
    if ($selectedSwitches.Count -gt 1) {
        throw 'Choose only one of -GUI/-Dashboard, -CLI, or -Config.'
    }
    if ($selectedSwitches.Count -eq 1) {
        if ($Mode -ne 'Default') {
            throw 'Do not combine -Mode with -GUI/-Dashboard, -CLI, or -Config.'
        }
        $Mode = $selectedSwitches[0]
    }

    if ($Mode -eq 'GUI') { $Mode = 'Dashboard' }

    if ($Mode -eq 'Config') {
        if (-not (Test-Path -LiteralPath $script:PTMRoot)) {
            New-Item -ItemType Directory -Path $script:PTMRoot -Force | Out-Null
        }
        Write-Host 'Default interface:' -ForegroundColor Cyan
        Write-Host '  [D] Dashboard in a Windows Terminal split pane'
        Write-Host '  [C] Legacy terminal menu'
        $choice = Read-Host 'Choose D or C'
        if ($choice -match '^(d|dashboard)$') { $defaultMode = 'Dashboard' }
        elseif ($choice -match '^(c|cli)$') { $defaultMode = 'CLI' }
        else { Write-Warning 'No change made.'; return }
        [System.IO.File]::WriteAllText(
            $script:PTMSettingsFile,
            (ConvertTo-Json -InputObject @{ DefaultMode = $defaultMode }),
            (New-Object System.Text.UTF8Encoding($false))
        )
        Write-Host ('PTM default interface set to ' + $defaultMode) -ForegroundColor Green
        return
    }

    if ($Mode -eq 'Default') {
        $Mode = 'Dashboard'
        if (Test-Path -LiteralPath $script:PTMSettingsFile) {
            try {
                $settings = Get-Content -LiteralPath $script:PTMSettingsFile -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                if ($settings.DefaultMode -in @('Dashboard','CLI')) { $Mode = [string]$settings.DefaultMode }
            } catch {
                Write-Warning 'PTM settings could not be read. Falling back to Dashboard.'
            }
        }
    }

    if ($Mode -eq 'Dashboard') {
        Start-PTMDashboard
        return
    }

    if (-not [Environment]::UserInteractive) {
        throw 'PTM requires an interactive terminal.'
    }

    $running = $true
    while ($running) {
        if ($script:PTMProfiles.Count -eq 0) { $script:PTMSelected = 0 }
        elseif ($script:PTMSelected -ge $script:PTMProfiles.Count) { $script:PTMSelected = $script:PTMProfiles.Count - 1 }
        Show-PTMHeader -Index $script:PTMSelected
        Write-Host 'Up/Down Select | N New | E Edit | D Delete | L Load | R Run | Q Exit' -ForegroundColor Green
        $key = [Console]::ReadKey($true)
        switch ($key.Key) {
            'UpArrow' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $script:PTMSelected = ($script:PTMSelected - 1 + $script:PTMProfiles.Count) % $script:PTMProfiles.Count
                }
            }
            'DownArrow' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $script:PTMSelected = ($script:PTMSelected + 1) % $script:PTMProfiles.Count
                }
            }
            'N' { New-PTMProfile }
            'E' {
                if ($script:PTMProfiles.Count -gt 0) { Edit-PTMProfile -Profile $script:PTMProfiles[$script:PTMSelected] }
            }
            'D' {
                if ($script:PTMProfiles.Count -gt 0) {
                    $item = $script:PTMProfiles[$script:PTMSelected]
                    $confirm = Read-Host ("Delete '{0}'? [y/N]" -f $item.Name)
                    if ($confirm -match '^(y|yes)$') {
                        $script:PTMProfiles = @($script:PTMProfiles | Where-Object { $_.Id -ne $item.Id })
                        $script:PTMSelected = [Math]::Max(0, [Math]::Min($script:PTMSelected, $script:PTMProfiles.Count - 1))
                        Save-PTMStore
                    }
                }
            }
            'L' {
                if ($script:PTMProfiles.Count -gt 0) {
                    Invoke-PTMProfile -Profile $script:PTMProfiles[$script:PTMSelected] -Load
                }
            }
            'R' {
                if ($script:PTMProfiles.Count -gt 0) {
                    Invoke-PTMProfile -Profile $script:PTMProfiles[$script:PTMSelected]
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
    if ($Name) {
        $script:PTMProfiles | Where-Object { $_.Name -like "*$Name*" }
    } else {
        $script:PTMProfiles
    }
}

Initialize-PTMStore
Set-Alias -Name ptm -Value Start-PTM -Scope Global
Export-ModuleMember -Function Start-PTM, Get-PTMProfile -Alias ptm
