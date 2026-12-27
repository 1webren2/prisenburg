$ErrorActionPreference = 'Stop'
$engine = Get-Command 'Godot*_console.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $engine) { throw '没有找到 Godot 4.x。请通过 Godot 编辑器导入 游戏工程/project.godot。' }
& $engine.Source --path (Join-Path $PSScriptRoot '游戏工程')
