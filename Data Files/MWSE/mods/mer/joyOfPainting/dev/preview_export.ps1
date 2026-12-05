[CmdletBinding()]
param(
    [string]$LuaPath,
    [string]$OutputDirectory,
    [ValidateRange(1, 30)][int]$SampleCount = 3,
    [switch]$Open
)
$ErrorActionPreference = 'Stop'
$dataFilesPath = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..\..\..')).Path
if (-not $LuaPath) {
    $luaCommand = Get-Command luajit.exe -ErrorAction SilentlyContinue
    if ($luaCommand) { $LuaPath = $luaCommand.Source }
    elseif (Test-Path -LiteralPath 'C:\Development\MWSE\MWSE\autocomplete\lua\lua.exe') {
        $LuaPath = 'C:\Development\MWSE\MWSE\autocomplete\lua\lua.exe'
    }
    else { throw 'Pass -LuaPath with a 32-bit LuaJIT interpreter compatible with MWSE/lib/imagelib.dll.' }
}
$LuaPath = (Resolve-Path -LiteralPath $LuaPath).Path
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $dataFilesPath 'MWSE\exports\Joy_of_Painting\Preview'
}
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
Push-Location -LiteralPath $dataFilesPath
try {
    $output = & $LuaPath (Join-Path $PSScriptRoot 'preview_export.lua') $dataFilesPath $OutputDirectory $SampleCount 2>&1
    $exitCode = $LASTEXITCODE
    $output | ForEach-Object { Write-Host $_ }
    if ($exitCode -ne 0) { throw "Preview exporter exited with code $exitCode." }
    $marker = $output | Where-Object { "$_".StartsWith('PREVIEW_HTML=') } | Select-Object -Last 1
    if (-not $marker) { throw 'Preview exporter did not report a finished HTML file.' }
    $previewPath = "$marker".Substring('PREVIEW_HTML='.Length)
    if ($Open) { Invoke-Item -LiteralPath $previewPath }
}
finally { Pop-Location }
