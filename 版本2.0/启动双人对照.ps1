$ErrorActionPreference = 'Stop'
$godot = (Get-Command Godot*_console.exe | Select-Object -First 1).Source
if (-not $godot) { throw '未找到 Godot。' }
& $godot --path (Join-Path $PSScriptRoot '游戏工程') res://scenes/duo_lab.tscn -- --animated
