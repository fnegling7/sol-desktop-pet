param([switch]$CheckOnly, [switch]$Preview, [switch]$FromCodex, [string]$AppDir = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
. (Join-Path $AppDir 'SolPaths.ps1')
$config = Initialize-SolConfiguration $AppDir
$root = Split-Path (Split-Path $AppDir -Parent) -Parent
$options = @{ WidgetFile = (Join-Path $AppDir 'widget.ps1'); FromCodex = $FromCodex }
if ($CheckOnly -or $Preview) { $options.CheckOnly = $true }
if ($Preview) { $options.PreviewPath = Join-Path $config.dataDir 'sol-preview.png' }
& (Join-Path $root 'code\PetHost.ps1') @options
