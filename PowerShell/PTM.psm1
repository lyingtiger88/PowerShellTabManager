$global:PTMRoot = Join-Path $env:LOCALAPPDATA 'PTM'
$global:PTMSessions = Join-Path $global:PTMRoot 'sessions'
$global:PTMQueueRoot = Join-Path $global:PTMRoot 'queue'
$global:PTMSessionId = [guid]::NewGuid().ToString('N')
$global:PTMQueue = Join-Path $global:PTMQueueRoot $global:PTMSessionId
$global:PTMOriginalPrompt = $function:prompt
New-Item -ItemType Directory -Force -Path $global:PTMSessions,$global:PTMQueue | Out-Null

function global:prompt {
    Get-ChildItem -LiteralPath $global:PTMQueue -Filter '*.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            $request = Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json
            if (Test-Path -LiteralPath $request.Script -PathType Leaf) {
                $source = Get-Content -LiteralPath $request.Script -Raw
                $block = [scriptblock]::Create($source)
                Invoke-Command -ScriptBlock $block -NoNewScope
                Remove-Item -LiteralPath $request.Script -Force -ErrorAction SilentlyContinue
            }
            Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
        } catch { Write-Warning "PTM request failed: $($_.Exception.Message)" }
    }
    if ($global:PTMOriginalPrompt) { & $global:PTMOriginalPrompt } else { "PS $($executionContext.SessionState.Path.CurrentLocation)> " }
}

$identity=[Security.Principal.WindowsIdentity]::GetCurrent()
$principal=[Security.Principal.WindowsPrincipal]::new($identity)
$elevated=$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$hostName=if($env:WT_SESSION){'Windows Terminal'}else{'PowerShell Console'}
[pscustomobject]@{Id=$global:PTMSessionId;Host="$hostName (PID $PID)";Elevated=[string]$elevated;CurrentDirectory=(Get-Location).Path} |
 ConvertTo-Json | Set-Content -LiteralPath (Join-Path $global:PTMSessions ($global:PTMSessionId+'.json')) -Encoding UTF8
Write-Host 'PTM connected. Requests are checked at each PowerShell prompt.' -ForegroundColor Cyan
