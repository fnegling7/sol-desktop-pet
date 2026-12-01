param([string]$WidgetPath = (Join-Path (Split-Path $PSScriptRoot -Parent) 'widget.ps1'), [switch]$CheckOnly, [switch]$Preview)
$ErrorActionPreference = 'Stop'
& $WidgetPath -CheckOnly:$CheckOnly -Preview:$Preview -FromCodex
