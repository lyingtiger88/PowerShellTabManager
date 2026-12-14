$script:PTMRoot = Join-Path $env:LOCALAPPDATA 'PTM'
$script:PTMSessions = Join-Path $script:PTMRoot 'sessions'
$script:PTMQueueRoot = Join-Path $script:PTMRoot 'queue'
$script:PTMSessionId = [guid]::NewGuid().ToString('N')
$script:PTMQueue = Join-Path $script:PTMQueueRoot $script:PTMSessionId
$script:PTMOriginalPrompt = $function:prompt
New-Item -ItemType Directory -Force -Path $script:PTMSessions,$script:PTMQueue | Out-Null

function global:prompt {
    Get-ChildItem -LiteralPath $script:PTMQueue -Filter '*.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            $request = Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json
            if (Test-Path -LiteralPath $request.Script -PathType Leaf) {
                $source = Get-Content -LiteralPath $request.Script -Raw
                $block = [scriptblock]::Create($source)
                if ($request.Action -eq 'Load') {
                    Invoke-Command -ScriptBlock $block -NoNewScope
                } elseif ($request.Action -eq 'Run') {
                    Invoke-Command -ScriptBlock $block -NoNewScope
                }
                Remove-Item -LiteralPath $request.Script -Force -ErrorAction SilentlyContinue
            }
            Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
        } catch { Write-Warning "PTM request failed: $($_.Exception.Message)" }
    }
    if ($script:PTMOriginalPrompt) { & $script:PTMOriginalPrompt } else { "PS $($executionContext.SessionState.Path.CurrentLocation)> " }
}

$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=[Security.Principal.WindowsPrincipal]::new($identity)
$elevated=$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$hostName=if($env:WT_SESSION){'Windows Terminal'}else{'PowerShell Console'}
[pscustomobject]@{Id=$script:PTMSessionId;Host="$hostName (PID $PID)";Elevated=[string]$elevated;CurrentDirectory=(Get-Location).Path} |
 ConvertTo-Json | Set-Content -LiteralPath (Join-Path $script:PTMSessions ($script:PTMSessionId+'.json')) -Encoding UTF8
Write-Host 'PTM connected. Requests are checked at each PowerShell prompt.' -ForegroundColor Cyan
