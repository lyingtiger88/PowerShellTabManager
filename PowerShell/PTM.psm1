$global:PTMRoot = Join-Path $env:LOCALAPPDATA 'PTM'
$global:PTMSessions = Join-Path $global:PTMRoot 'sessions'
$global:PTMQueueRoot = Join-Path $global:PTMRoot 'queue'
$global:PTMSessionId = [guid]::NewGuid().ToString('N')
$global:PTMQueue = Join-Path $global:PTMQueueRoot $global:PTMSessionId
$global:PTMOriginalPrompt = $function:prompt

New-Item -ItemType Directory -Force -Path $global:PTMSessions, $global:PTMQueue | Out-Null

function global:prompt {
    Get-ChildItem -LiteralPath $global:PTMQueue -Filter '*.json' -File -ErrorAction SilentlyContinue |
        Sort-Object Name |
        ForEach-Object {
            $requestFile = $_.FullName
            $request = $null

            try {
                $request = Get-Content -LiteralPath $requestFile -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                $scriptPath = [string]$request.Script
                $expectedRoot = [IO.Path]::GetFullPath($global:PTMQueue) + [IO.Path]::DirectorySeparatorChar
                $resolvedScript = [IO.Path]::GetFullPath($scriptPath)

                if (-not $resolvedScript.StartsWith($expectedRoot, [StringComparison]::OrdinalIgnoreCase) -or
                    [IO.Path]::GetExtension($resolvedScript) -ne '.ps1') {
                    throw 'Rejected a queued script outside the PTM session queue.'
                }

                if (Test-Path -LiteralPath $resolvedScript -PathType Leaf) {
                    $source = Get-Content -LiteralPath $resolvedScript -Raw -ErrorAction Stop
                    $block = [scriptblock]::Create($source)

                    switch ([string]$request.Action) {
                        'Load' { Invoke-Command -ScriptBlock $block -NoNewScope }
                        'Run'  { & $block }
                        default { throw "Unsupported PTM action: $($request.Action)" }
                    }
                }
            }
            catch {
                Write-Warning "PTM request failed: $($_.Exception.Message)"
            }
            finally {
                if ($request -and $request.Script -and (Test-Path -LiteralPath $request.Script)) {
                    Remove-Item -LiteralPath $request.Script -Force -ErrorAction SilentlyContinue
                }
                Remove-Item -LiteralPath $requestFile -Force -ErrorAction SilentlyContinue
            }
        }

    if ($global:PTMOriginalPrompt) {
        & $global:PTMOriginalPrompt
    }
    else {
        "PS $($executionContext.SessionState.Path.CurrentLocation)> "
    }
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
$elevated = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$hostName = if ($env:WT_SESSION) { 'Windows Terminal' } else { 'PowerShell Console' }

[pscustomobject]@{
    Id = $global:PTMSessionId
    Host = "$hostName (PID $PID)"
    Elevated = [string]$elevated
    CurrentDirectory = (Get-Location).Path
} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $global:PTMSessions ($global:PTMSessionId + '.json')) -Encoding UTF8

Write-Host 'PTM connected. Requests are checked at each PowerShell prompt.' -ForegroundColor Cyan
