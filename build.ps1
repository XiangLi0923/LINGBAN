param([Parameter(Mandatory=$true)][string]$Engine,[ValidatePattern('^[a-z0-9-]+$')][string]$OutputName='desktop')
$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
$runtime=(Resolve-Path -LiteralPath $Engine).Path
$console=$runtime.Replace('_win64.exe','_win64_console.exe')
if (-not ((& $console --version) -match '^4\.7\.2\.')) { throw 'Godot 4.7.2 required' }
$dest=Join-Path $PSScriptRoot "builds\$OutputName\lingban-harbor"
if (Test-Path -LiteralPath $dest) { throw 'Use a clean checkout or a fresh output folder' }
$env:LINGBAN_PACK=$dest
try { & $console --headless --path game --script pack.gd }
finally { $env:LINGBAN_PACK=$null }
if ($LASTEXITCODE -ne 0) { throw 'PCK build failed' }
New-Item -ItemType Directory -Path "$dest\bin" | Out-Null
Copy-Item -LiteralPath $runtime -Destination "$dest\bin\LingbanRuntime.exe"
$files=(Get-ChildItem -LiteralPath 'game\desktop' -Filter '*.cs').FullName
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /target:winexe /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.Web.Extensions.dll /resource:game\art\mint.png,mint /resource:game\art\sprites.png,sprites "/out:$dest\Lingban.exe" game\Launcher.cs $files
if ($LASTEXITCODE -ne 0) { throw 'Launcher compile failed' }
Copy-Item -LiteralPath 'PLAY.txt' -Destination $dest
$archive="builds\$OutputName\Lingban-Desktop.zip"
Compress-Archive -LiteralPath $dest -DestinationPath $archive
Get-FileHash $archive
