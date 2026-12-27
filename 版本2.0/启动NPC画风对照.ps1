$ErrorActionPreference='Stop'
$engineExe=(Get-Command Godot*_console.exe | Select-Object -First 1).Source
if (-not $engineExe) { throw '未找到 Godot。' }
& $engineExe --path (Join-Path $PSScriptRoot '游戏工程') res://scenes/generic_npc_style_lab.tscn
