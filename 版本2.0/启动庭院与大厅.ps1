param([switch]$SmokeTest)
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot '启动游戏.ps1') -Arrival -SmokeTest:$SmokeTest
