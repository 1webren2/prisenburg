$ErrorActionPreference = 'Stop'
try {
    $url = 'http://127.0.0.1:8088'
    $healthy = $false
    try { $healthy = (Invoke-RestMethod -Uri "$url/api/health" -TimeoutSec 2).app -eq 'prisenburg-portal' } catch {}
    if (-not $healthy) {
        $nodeExe = (Get-Command node -ErrorAction Stop).Source
        $artifactDir = Join-Path $PSScriptRoot 'artifacts'
        New-Item -ItemType Directory -Path $artifactDir -Force | Out-Null
        Start-Process -FilePath $nodeExe -ArgumentList 'server.cjs' -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -RedirectStandardOutput (Join-Path $artifactDir 'server.log') -RedirectStandardError (Join-Path $artifactDir 'server-error.log')
        for ($attempt = 0; $attempt -lt 30; $attempt++) {
            Start-Sleep -Milliseconds 200
            try { $healthy = (Invoke-RestMethod -Uri "$url/api/health" -TimeoutSec 1).app -eq 'prisenburg-portal' } catch {}
            if ($healthy) { break }
        }
        if (-not $healthy) { throw '网页服务未能启动，请检查8088端口和web/artifacts中的日志。' }
    }
    Start-Process $url
} catch {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, '普里森堡网页启动失败') | Out-Null
    exit 1
}
