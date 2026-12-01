param([Parameter(Mandatory=$true)][ValidateSet('Enable','Disable')][string]$Mode)
$ErrorActionPreference='Stop'
$appDir=Join-Path $PSScriptRoot 'gpt-niang-usage'
. (Join-Path $appDir 'SolPaths.ps1')
$null=Initialize-SolConfiguration $appDir
. (Join-Path $appDir 'runtime\supervisor-task.ps1')
if ($Mode -eq 'Enable') {
    $info=Get-WidgetSupervisorInfo $appDir
    if (Get-WidgetSupervisorTask $info) { Start-WidgetSupervisorTask $appDir }
    else { $null=Register-WidgetSupervisorTask $appDir }
} else {
    Unregister-WidgetSupervisorTask $appDir
}
