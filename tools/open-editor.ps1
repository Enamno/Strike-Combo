<#
.SYNOPSIS
    Abre el proyecto game/ en el editor de Godot portable.
#>
$ErrorActionPreference = "Stop"

$GodotDir = Join-Path $PSScriptRoot "godot"
$ProjectDir = Join-Path $PSScriptRoot "..\game" | Resolve-Path

$exe = Get-ChildItem $GodotDir -Filter "Godot_v*_win64.exe" -ErrorAction SilentlyContinue |
       Where-Object { $_.Name -notmatch "console" } | Select-Object -First 1
if (-not $exe) { throw "Godot no está instalado. Ejecuta primero: .\tools\setup-godot.ps1" }

Start-Process $exe.FullName -ArgumentList "--path", "`"$ProjectDir`"", "--editor"
