function Get-SolConfigPath([string]$AppDir) {
    $fullPath = [IO.Path]::GetFullPath($AppDir).TrimEnd('\').ToLowerInvariant()
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $key = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($fullPath))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
    return Join-Path $env:LOCALAPPDATA ('SolDesktopPet\installations\' + $key + '\installation.json')
}

function Initialize-SolConfiguration([string]$AppDir) {
    $file = Get-SolConfigPath $AppDir
    $node = Get-Command node.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
    $candidates = @($env:CODEX_PRIMARY_RUNTIME_NODE, $node, (Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe'))
    $node = $candidates | Where-Object { $_ -and [IO.File]::Exists($_) } | Select-Object -First 1
    $codex = Get-Command codex.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
    if (!$codex) {
        $bin = Join-Path $env:LOCALAPPDATA 'OpenAI\Codex\bin'
        if ([IO.Directory]::Exists($bin)) {
            $codex = @(Get-Item -LiteralPath (Join-Path $bin 'codex.exe') -ErrorAction SilentlyContinue
                Get-ChildItem -LiteralPath $bin -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                    Get-Item -LiteralPath (Join-Path $_.FullName 'codex.exe') -ErrorAction SilentlyContinue
                }) | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1 -ExpandProperty FullName
        }
    }
    $config = [ordered]@{
        version = '1.15.4'
        appDir = [IO.Path]::GetFullPath($AppDir)
        marketplaceRoot = Split-Path $AppDir -Parent
        dataDir = Join-Path $env:LOCALAPPDATA 'SolDesktopPet\state'
        nodePath = [string]$node
        codexPath = [string]$codex
    }
    $null = [IO.Directory]::CreateDirectory($config.dataDir)
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
    $json = $config | ConvertTo-Json
    if (![IO.File]::Exists($file) -or [IO.File]::ReadAllText($file) -cne $json) {
        $tmp = $file + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
        try {
            [IO.File]::WriteAllText($tmp, $json, [Text.UTF8Encoding]::new($false))
            try { [IO.File]::Move($tmp, $file) }
            catch [IO.IOException] {
                if (![IO.File]::Exists($file)) { throw }
                [IO.File]::Replace($tmp, $file, [System.Management.Automation.Language.NullString]::Value)
            }
        } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
    }
    return [pscustomobject]$config
}
