$ErrorActionPreference = 'Stop'
$projectPath = Join-Path $PSScriptRoot '游戏工程'
$engine = (Get-Command Godot*_console.exe -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $engine) { throw '没有找到 Godot 4，请先配置 Godot 的命令行路径。' }
$imported = Join-Path $projectPath '.godot/imported/CastleHall.glb-*.scn'
if (-not (Test-Path -Path $imported)) {
    & $engine --headless --path $projectPath --import
    if ($LASTEXITCODE -ne 0) { throw '大厅模型导入失败。' }
}
& $engine --path $projectPath res://scenes/hall_3d.tscn
exit $LASTEXITCODE
