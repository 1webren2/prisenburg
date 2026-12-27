param([switch]$Continue)
$projectPath=Join-Path $PSScriptRoot '游戏工程'
$engineExe=(Get-Command 'Godot*_console.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $engineExe) { throw '没有找到Godot。请使用网站入口或检查本机Godot安装。' }
$launchArgs=@('--path',('"'+$projectPath+'"'),'res://scenes/player_chapter.tscn')
if ($Continue) { $launchArgs+=@('--','--continue-play') }
Start-Process -FilePath $engineExe -ArgumentList $launchArgs -WorkingDirectory $projectPath
