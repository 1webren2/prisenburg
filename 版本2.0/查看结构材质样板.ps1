param([switch]$SmokeTest)
$ErrorActionPreference='Stop'
$previousAppData=$env:APPDATA
$launchCode=1
try {
    $projectDir=Join-Path $PSScriptRoot '游戏工程'
    if (-not (Test-Path -LiteralPath (Join-Path $projectDir 'project.godot'))) {
        throw "找不到游戏工程：$projectDir"
    }
    $engineExe=(Get-Command 'Godot*_console.exe' -ErrorAction Stop | Select-Object -First 1).Source
    $env:APPDATA=Join-Path $projectDir 'artifacts/structure_sample_appdata'
    $launchArgs=@('--path',$projectDir,'res://scenes/structure_sample_v8.tscn')
    if ($SmokeTest) { $launchArgs+=@('--quit-after','60') }
    & $engineExe @launchArgs
    $launchCode=$LASTEXITCODE
} catch {
    Write-Host ("样板启动失败："+$_.Exception.Message) -ForegroundColor Red
} finally { $env:APPDATA=$previousAppData }
exit $launchCode
