#requires -Version 5.1
param(
    [ValidatePattern('^[a-p]{32}$')][string]$ExtensionId,
    [string]$HostPath
)

$ErrorActionPreference = 'Stop'
if (!$HostPath) {
    $HostPath = Join-Path $PSScriptRoot 'Drownin-Playlist-Host.exe'
    if (!(Test-Path -LiteralPath $HostPath -PathType Leaf)) {
        $HostPath = Join-Path $PSScriptRoot 'dist\Drownin-Playlist-Host.exe'
    }
}
if (!$ExtensionId) {
    $extensionManifest = Join-Path $PSScriptRoot 'Brave Extension\manifest.json'
    if (!(Test-Path -LiteralPath $extensionManifest -PathType Leaf)) {
        $extensionManifest = Join-Path $PSScriptRoot 'extension\manifest.json'
    }
    $extensionKey = (Get-Content -LiteralPath $extensionManifest -Raw | ConvertFrom-Json).key
    if (!$extensionKey) { throw 'The Brave extension public key is missing.' }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $digest = $sha.ComputeHash([Convert]::FromBase64String($extensionKey)) } finally { $sha.Dispose() }
    $hex = [BitConverter]::ToString($digest, 0, 16).Replace('-', '')
    $ExtensionId = -join ($hex.ToCharArray() | ForEach-Object { [char](97 + [Convert]::ToInt32([string]$_, 16)) })
}
$exe = (Resolve-Path -LiteralPath $HostPath).Path
$manifestPath = Join-Path (Split-Path -Parent $exe) 'com.drownin.playlist.json'
$manifest = @{
    name = 'com.drownin.playlist'
    description = 'Drownin Playlist bridge'
    path = $exe
    type = 'stdio'
    allowed_origins = @("chrome-extension://$ExtensionId/")
} | ConvertTo-Json
[IO.File]::WriteAllText($manifestPath, $manifest, [Text.UTF8Encoding]::new($false))
# Some Brave builds use the Chromium-compatible Chrome registry location.
foreach ($browser in 'BraveSoftware\Brave-Browser','Google\Chrome') {
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey("Software\$browser\NativeMessagingHosts\com.drownin.playlist")
    try { $key.SetValue('', $manifestPath, [Microsoft.Win32.RegistryValueKind]::String) } finally { $key.Dispose() }
}
Write-Output "Drownin Playlist host registered for $ExtensionId."
