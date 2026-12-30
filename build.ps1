#requires -Version 5.1

$ErrorActionPreference = 'Stop'
$framework = if ([Environment]::Is64BitOperatingSystem) { 'Framework64' } else { 'Framework' }
$compiler = Join-Path $env:WINDIR "Microsoft.NET\$framework\v4.0.30319\csc.exe"
if (!(Test-Path -LiteralPath $compiler -PathType Leaf)) {
    throw 'The .NET Framework 4.x C# compiler was not found.'
}

$dist = Join-Path $PSScriptRoot 'dist'
New-Item -ItemType Directory -Path $dist -Force | Out-Null
$output = Join-Path $dist 'Drownin-Mini-Lecteur.exe'
$launcher = Join-Path $PSScriptRoot 'src\Launch.cs'
$bridge = Join-Path $PSScriptRoot 'src\PlaylistBridge.cs'
$player = Join-Path $PSScriptRoot 'src\MiniLecteur.ps1'
$icon = Join-Path $PSScriptRoot 'assets\Drownin.ico'

$compilerArgs = @('/nologo', '/target:winexe', '/optimize+', '/r:System.Windows.Forms.dll',
    "/win32icon:$icon", "/resource:$player,MiniLecteur.ps1", "/out:$output", $launcher, $bridge)
& $compiler @compilerArgs
if ($LASTEXITCODE -ne 0) { throw "Compilation failed (exit code $LASTEXITCODE)." }

$hostPath = Join-Path $dist 'Drownin-Playlist-Host.exe'
& $compiler /nologo /target:exe /optimize+ /define:NATIVE_HOST "/out:$hostPath" $bridge
if ($LASTEXITCODE -ne 0) { throw "Playlist host compilation failed (exit code $LASTEXITCODE)." }

Write-Output $output
