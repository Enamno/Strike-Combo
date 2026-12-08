<#
.SYNOPSIS
    Descarga Godot 4 (portable) en tools/godot y lo deja en modo autocontenido.

.DESCRIPTION
    - Obtiene la última versión estable desde GitHub (o la indicada con -Version).
    - Extrae el editor en tools/godot/.
    - Crea el archivo "._sc_" para que Godot guarde su configuración en
      tools/godot/editor_data/ y no en AppData (nada queda en el disco C:).

.EXAMPLE
    .\tools\setup-godot.ps1
    .\tools\setup-godot.ps1 -Version 4.4.1
#>
param(
    [string]$Version = ""   # vacío = última estable
)

$ErrorActionPreference = "Stop"
$GodotDir = Join-Path $PSScriptRoot "godot"

# --- 1. Resolver la versión y la URL de descarga -----------------------------
if ($Version) {
    $tag = "$Version-stable"
    $release = Invoke-RestMethod "https://api.github.com/repos/godotengine/godot/releases/tags/$tag"
} else {
    $release = Invoke-RestMethod "https://api.github.com/repos/godotengine/godot/releases/latest"
    $tag = $release.tag_name
}

$asset = $release.assets | Where-Object { $_.name -match '^Godot_v.*_win64\.exe\.zip$' } | Select-Object -First 1
if (-not $asset) { throw "No se encontró el binario win64 para $tag." }

# --- 2. Descargar y extraer --------------------------------------------------
New-Item -ItemType Directory -Force $GodotDir | Out-Null
$zip = Join-Path $GodotDir $asset.name

Write-Host "Descargando Godot $tag ..."
Invoke-WebRequest $asset.browser_download_url -OutFile $zip

Write-Host "Extrayendo ..."
Expand-Archive $zip -DestinationPath $GodotDir -Force
Remove-Item $zip

# --- 3. Modo autocontenido ---------------------------------------------------
New-Item -ItemType File -Force (Join-Path $GodotDir "._sc_") | Out-Null
Set-Content (Join-Path $GodotDir "VERSION.txt") $tag -Encoding utf8

Write-Host "Listo: Godot $tag instalado en $GodotDir (modo autocontenido)."
