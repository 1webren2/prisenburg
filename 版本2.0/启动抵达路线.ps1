param([switch]$SmokeTest)

$ErrorActionPreference = 'Stop'
$projectDir = Join-Path $PSScriptRoot '游戏工程'
$engineCommand = Get-Command 'Godot*_console.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
$engineExe = if ($engineCommand) { $engineCommand.Source } else { $null }
if (-not $engineExe) {
    $packageDir = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
    $engineExe = Get-ChildItem -Path (Join-Path $packageDir 'GodotEngine.GodotEngine_*\Godot*_console.exe') -File -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $engineExe) { throw '未找到 Godot，请确认 Godot 已安装。' }
if (-not (Test-Path -LiteralPath (Join-Path $projectDir 'project.godot'))) {
    throw "未找到游戏工程：$projectDir"
}

$artifactDir = Join-Path $projectDir 'artifacts'
$launchAppData = Join-Path $artifactDir 'arrival_launch_appdata'
New-Item -ItemType Directory -Force -Path $launchAppData | Out-Null
$originalAppData = $env:APPDATA
try {
    # Only this process and its Godot child use the project-local runtime data.
    $env:APPDATA = $launchAppData
    $engineArgs = @('--path', $projectDir, '--log-file', (Join-Path $artifactDir 'arrival_launch.log'), 'res://scenes/arrival_route.tscn')
    if ($SmokeTest) { $engineArgs += @('--quit-after', '120') }
    & $engineExe @engineArgs
    $launchExit = $LASTEXITCODE
} finally {
    $env:APPDATA = $originalAppData
}
if ($launchExit -ne 0) {
    throw "游戏启动失败（退出码 $launchExit），详情见 $artifactDir\arrival_launch.log"
}
