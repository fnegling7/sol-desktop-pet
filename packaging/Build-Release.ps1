param(
    [Parameter(Mandatory=$true)][string]$PetDirectory,
    [Parameter(Mandatory=$true)][string]$OutputDirectory,
    [Parameter(Mandatory=$true)][string]$WorkDirectory
)
$ErrorActionPreference = 'Stop'
$pet = (Resolve-Path -LiteralPath $PetDirectory).Path
$out = [IO.Path]::GetFullPath($OutputDirectory)
$work = [IO.Path]::GetFullPath($WorkDirectory)
$repository = Split-Path $PSScriptRoot -Parent
$stage = Join-Path $work ('stage-' + [Guid]::NewGuid().ToString('N'))
$null = [IO.Directory]::CreateDirectory($stage)
$null = [IO.Directory]::CreateDirectory($out)
$utfBom = [Text.UTF8Encoding]::new($true)
$utf = [Text.UTF8Encoding]::new($false)

function Add-ReleaseFile([string]$Source, [string]$Relative) {
    $path = Join-Path $stage $Relative
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    [IO.File]::Copy($Source, $path, $false)
}
function Edit-ReleaseFile([string]$Relative, [hashtable]$Replacements, [string]$Prefix='') {
    $path = Join-Path $stage $Relative
    $s = [IO.File]::ReadAllText($path)
    foreach ($key in $Replacements.Keys) {
        if (!$s.Contains($key)) { throw "Unexpected release source in $Relative. Missing: $key" }
        $s = $s.Replace($key, $Replacements[$key])
    }
    $encoding = if ($Relative.EndsWith('.ps1')) { $utfBom } else { $utf }
    [IO.File]::WriteAllText($path, $Prefix + $s, $encoding)
}

$transition = 'assets\motion15\links.pack'
$baseFiles = @('assets\lines.json','assets\motion13\motion.json','assets\motion14\motion.json','assets\motion15\poses.pack','assets\motion15\gait.pack','code\PetHost.ps1')
foreach ($name in @('action-lines.json','arena-hair.pack','continuity.json','fan-wheel.png','gait120.idx','inbetween120.json','inbetween60.json','library-numbers.json','motion-grids.bin','Pet.xaml','PetBehavior.ps1','PetColors.ps1','PetHost.ps1','PetMenu.ps1','replies.json','SolMotion1122.dll','SolQuoteEditor.ps1','SolVoice.ps1','video-scenes.json','sol-voice\index.json')) {
    $baseFiles += 'code\final\' + $name
}
foreach ($name in @('arena-art-NOTICE.txt','GPTNiangUsage-LICENSE.txt','meow-ai-arena-LICENSE.txt','quotes-LICENSE.txt','动作参考.txt')) { $baseFiles += 'licenses\' + $name }
foreach ($name in $baseFiles) { Add-ReleaseFile (Join-Path $pet $name) $name }
$voices = (Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $pet 'code\final\sol-voice\index.json') | ConvertFrom-Json).PSObject.Properties
$voiceFiles = @($voices | ForEach-Object {$_.Value.file} | Sort-Object -Unique)
if ($voiceFiles.Count -ne 159) { throw 'Expected 159 indexed voice clips in v1.15.4.' }
foreach ($name in $voiceFiles) {
    if ($name -ne [IO.Path]::GetFileName($name) -or !$name.EndsWith('.flac')) { throw 'Invalid voice path.' }
    $relative = 'code\final\sol-voice\' + $name
    Add-ReleaseFile (Join-Path $pet $relative) $relative
}
$plugin = 'gpt-niang-usage'
$app = 'codex\' + $plugin
$vendor = Join-Path $pet ('Codex联动\' + $plugin)
$pluginFiles = @('.mcp.json','.codex-plugin\plugin.json','package.json','launch.vbs','supervisor.vbs','assets\quote-layouts.json','assets\quotes.json','assets\quotes-LICENSE.txt')
foreach ($name in @('control.mjs','detect-plan.mjs','mcp.mjs','metadata.mjs','plan.mjs','quote-layout.ps1','quotes.ps1','refresh-client.mjs','refresh-queue.mjs','start-supervisor.ps1','supervisor.ps1','supervisor-task.ps1','thread-speed.mjs','usage.mjs','watch.mjs','worker-state.mjs')) { $pluginFiles += 'runtime\' + $name }
foreach ($name in $pluginFiles) { Add-ReleaseFile (Join-Path $vendor $name) ($app + '\' + $name) }
Add-ReleaseFile (Join-Path $pet 'Codex联动\.agents\plugins\marketplace.json') 'codex\.agents\plugins\marketplace.json'
Add-ReleaseFile (Join-Path $pet 'Codex联动\LICENSE') 'codex\LICENSE'
Add-ReleaseFile (Join-Path $PSScriptRoot 'widget.ps1') ($app + '\widget.ps1')
Add-ReleaseFile (Join-Path $PSScriptRoot 'SolPaths.ps1') ($app + '\SolPaths.ps1')
Add-ReleaseFile (Join-Path $PSScriptRoot 'start-widget.ps1') ($app + '\runtime\start-widget.ps1')
Add-ReleaseFile (Join-Path $PSScriptRoot 'sol-config.mjs') ($app + '\runtime\sol-config.mjs')
Add-ReleaseFile (Join-Path $repository 'README.md') 'README.md'
Add-ReleaseFile (Join-Path $PSScriptRoot 'Set-CodexIntegration.ps1') 'codex\Set-CodexIntegration.ps1'
foreach ($choice in @('Enable','Disable')) {
    $wrapper = '@echo off' + [Environment]::NewLine + '"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0Set-CodexIntegration.ps1" -Mode ' + $choice + [Environment]::NewLine + 'if errorlevel 1 pause' + [Environment]::NewLine
    [IO.File]::WriteAllText((Join-Path $stage ('codex\' + $choice + '-Codex.cmd')), $wrapper, [Text.Encoding]::ASCII)
}
$metaPath = Join-Path $stage ($app + '\.codex-plugin\plugin.json')
$meta = Get-Content -LiteralPath $metaPath -Raw -Encoding UTF8 | ConvertFrom-Json
$meta.interface.PSObject.Properties.Remove('composerIcon')
$meta.interface.PSObject.Properties.Remove('logo')
$meta.interface.displayName = 'Sol 桌宠'
$meta.interface.shortDescription = 'Sol 桌宠的 Codex 额度查询。'
$meta.interface.longDescription = '查询当前 Windows 用户已登录的 Codex CLI 所报告的额度，可在 Sol 桌宠中显示。'
$meta.description = $meta.interface.shortDescription
$meta.version = '1.15.4'
[IO.File]::WriteAllText($metaPath, ($meta | ConvertTo-Json -Depth 8), $utf)
$license = Join-Path $stage 'licenses\GPTNiangUsage-LICENSE.txt'
$sourceNotice = [IO.File]::ReadAllText($license)
$sourceNotice = $sourceNotice.Replace('Copyright (c) 2026 Local GPT Niang Widget contributors', "Copyright (c) 2026 Local GPT Niang Widget contributors" + [Environment]::NewLine + "Copyright (c) 2026 T7moris" + [Environment]::NewLine + "Copyright (c) 2026 GPT-Niang contributors")
[IO.File]::WriteAllText($license,$sourceNotice,$utfBom)

Edit-ReleaseFile 'code\final\PetHost.ps1' @{
    'GPTNiangUsage\state\sol-desktop-error.txt' = 'SolDesktopPet\state\sol-desktop-error.txt'
    '$script:configPath=Join-Path $script:appDir ''installation.json''' = ('. (Join-Path $script:appDir ''SolPaths.ps1'')' + [Environment]::NewLine + '$script:configPath=Get-SolConfigPath $script:appDir')
    'function Ensure-QuotaWorker([long]$now){' = ('function Ensure-QuotaWorker([long]$now){' + [Environment]::NewLine + '  if(!$script:config.nodePath -or !$script:config.codexPath){return}')
}
$runtime = $app + '\runtime\'
Edit-ReleaseFile ($runtime + 'supervisor-task.ps1') @{
     'Join-Path $root ''installation.json''' = 'Get-SolConfigPath $root'
    'GPT Niang Usage - ' = 'Sol Desktop Pet - '
} ('. (Join-Path (Split-Path $PSScriptRoot -Parent) ''SolPaths.ps1'')' + [Environment]::NewLine)
Edit-ReleaseFile ($runtime + 'supervisor.ps1') @{'Local\GPTNiangSupervisor-'='Local\SolDesktopPetSupervisor-'}
Edit-ReleaseFile ($runtime + 'start-supervisor.ps1') @{
    'Join-Path $appDir ''installation.json''' = 'Get-SolConfigPath $appDir'
}
foreach ($name in @('control.mjs','mcp.mjs','detect-plan.mjs')) {
    Edit-ReleaseFile ($runtime + $name) @{"path.join(root,'installation.json')"='solConfigPath(root)'} ("import { solConfigPath } from './sol-config.mjs';" + [Environment]::NewLine)
}
Edit-ReleaseFile ($runtime + 'refresh-client.mjs') @{'path.dirname(configPath)'='config.appDir'}

$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$flags = @('/nologo','/optimize+','/platform:x64','/target:winexe','/codepage:65001','/r:System.Windows.Forms.dll','/r:System.Drawing.dll')
& $compiler @flags ('/out:' + (Join-Path $stage 'Sol.exe')) (Join-Path $PSScriptRoot 'Launcher.cs')
if ($LASTEXITCODE -ne 0) { throw 'Launcher compilation failed.' }
$actions = Get-Content -LiteralPath (Join-Path $stage 'code\final\library-numbers.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if ($actions.Count -ne 121) { throw 'Unexpected action count.' }
foreach ($f in Get-ChildItem -LiteralPath $stage -Force -Recurse -File | Where-Object {$_.Extension -in '.ps1','.mjs','.json','.vbs','.txt','.md','.xaml'}) {
    $content = [IO.File]::ReadAllText($f.FullName)
    if ($content -match '(?i)(?:[a-z]:[\\/]+(?:Users|Download)[\\/]|(?:gh[pousr]_[a-z0-9]{30,}|github_pat_[a-z0-9_]{35,}|sk-(?:proj-)?[a-z0-9_-]{25,}))') {
        throw ('Personal path or credential in ' + $f.Name)
    }
}
Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
$core = Join-Path $work ('core-' + [Guid]::NewGuid().ToString('N') + '.zip')
$stream = [IO.File]::Open($core, [IO.FileMode]::CreateNew)
try {
    $zip = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create, $true)
    try {
        foreach ($f in Get-ChildItem -LiteralPath $stage -Recurse -Force -File) {
            $entry = $f.FullName.Substring($stage.Length+1).Replace('\','/')
            $level = if ($f.Extension -in '.bin','.pack','.flac','.png') { [IO.Compression.CompressionLevel]::NoCompression } else { [IO.Compression.CompressionLevel]::Optimal }
            $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$f.FullName,$entry,$level)
        }
    } finally { $zip.Dispose() }
} finally { $stream.Dispose() }
$dataName = 'Sol-1.15.4-Transitions.bin'
$dataOut = Join-Path $out $dataName
if (![IO.File]::Exists($dataOut)) { [IO.File]::Copy((Join-Path $pet $transition),$dataOut,$false) }
$expected = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $pet $transition)).Hash
if ((Get-FileHash -Algorithm SHA256 -LiteralPath $dataOut).Hash -ne $expected) { throw 'Transition payload hash mismatch.' }
$hashFile = Join-Path $work 'transitions.sha256'
[IO.File]::WriteAllText($hashFile,$expected,[Text.Encoding]::ASCII)
$setup = Join-Path $out 'Sol-1.15.4-Windows-Setup.exe'
$compiled = Join-Path $work ('setup-' + [Guid]::NewGuid().ToString('N') + '.exe')
& $compiler @flags '/r:System.IO.Compression.dll' '/r:Microsoft.CSharp.dll' ('/resource:' + $core + ',Sol.Core.zip') ('/resource:' + $hashFile + ',Sol.Transitions.sha256') ('/out:' + $compiled) (Join-Path $PSScriptRoot 'Setup.cs')
if ($LASTEXITCODE -ne 0) { throw 'Installer compilation failed.' }
[IO.File]::Copy($compiled,$setup,$true)
$checks = @(foreach ($path in @($setup,$dataOut)) { (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() + '  ' + [IO.Path]::GetFileName($path) })
[IO.File]::WriteAllLines((Join-Path $out 'SHA256SUMS.txt'),[string[]]$checks,[Text.Encoding]::ASCII)
Write-Output "Built $setup"
Write-Output $checks
