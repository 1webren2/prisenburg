param([switch]$SmokeTest, [switch]$Gate, [switch]$Arrival, [switch]$Corridor, [switch]$Bedroom, [switch]$Study)
$ErrorActionPreference = 'Stop'
$projectDir = Join-Path $PSScriptRoot '游戏工程'
$engineExe = (Get-Command 'Godot*_console.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $engineExe) {
    $packageDir = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
    $engineExe = Get-ChildItem -Path (Join-Path $packageDir 'GodotEngine.GodotEngine_*\Godot*_console.exe') -File -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $engineExe) { throw '未找到 Godot，请确认 Godot 已安装。' }
$artifactDir = Join-Path $projectDir 'artifacts'
New-Item -ItemType Directory -Force -Path $artifactDir | Out-Null
$originalAppData = $env:APPDATA
try {
    if ($SmokeTest -or $Gate -or $Arrival -or $Corridor -or $Bedroom -or $Study) {
        $env:APPDATA = Join-Path $artifactDir 'opening_launch_appdata'
    }
    $engineArgs = @('--path', $projectDir, '--log-file', (Join-Path $artifactDir 'opening_launch.log'))
    if ($Study) { $engineArgs += 'res://scenes/opening_study.tscn' }
    elseif ($Bedroom) { $engineArgs += 'res://scenes/opening_bedroom.tscn' }
    elseif ($Arrival -or $Corridor) { $engineArgs += 'res://scenes/opening_arrival.tscn' }
    elseif ($Gate) { $engineArgs += 'res://scenes/opening_gate.tscn' }
    if ($SmokeTest) { $engineArgs += '--headless' }
    $gameArgs = @()
    if ($Corridor) { $gameArgs += '--arrival-corridor' }
    if ($SmokeTest) { $gameArgs += '--opening-smoke' }
    if ($gameArgs.Count -gt 0) { $engineArgs += '--'; $engineArgs += $gameArgs }
    & $engineExe @engineArgs
    $launchExit = $LASTEXITCODE
} finally { $env:APPDATA = $originalAppData }
if ($launchExit -ne 0) { throw "游戏启动失败（退出码 $launchExit），详情见 $artifactDir\opening_launch.log" }
