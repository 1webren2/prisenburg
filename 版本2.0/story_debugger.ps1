$ErrorActionPreference = 'Stop'
$projectPath = Join-Path $PSScriptRoot '游戏工程'
$engineExe = (Get-Command 'Godot*_console.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $engineExe) { throw '没有找到 Godot，请检查本机安装。' }
$guiExe = $engineExe -replace '_console.exe$', '.exe'
if (Test-Path -LiteralPath $guiExe) { $engineExe = $guiExe }
$debugData = Join-Path $projectPath 'artifacts\story_debugger_appdata'
New-Item -ItemType Directory -Force -Path $debugData | Out-Null
$originalData = $env:APPDATA
try {
    $env:APPDATA = $debugData
    $launchArgs = @('--path', ('"' + $projectPath + '"'), 'res://scenes/story_debugger.tscn')
    Start-Process -FilePath $engineExe -ArgumentList $launchArgs -WorkingDirectory $projectPath -WindowStyle Normal
} finally { $env:APPDATA = $originalData }
