param([switch]$SmokeTest)
$ErrorActionPreference='Stop'
$projectDir=Join-Path $PSScriptRoot '游戏工程'
$engineExe=(Get-Command 'Godot*_console.exe' -ErrorAction Stop | Select-Object -First 1).Source
$previousAppData=$env:APPDATA
try {
 $env:APPDATA=Join-Path $projectDir 'artifacts/castle_building_appdata'
 $engineArgs=@('--path',$projectDir,'res://scenes/prisenburg_castle.tscn')
 if($SmokeTest){$engineArgs+=@('--quit-after','60')}
 & $engineExe @engineArgs
 $code=$LASTEXITCODE
} finally { $env:APPDATA=$previousAppData }
exit $code