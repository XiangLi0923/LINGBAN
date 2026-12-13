param([Parameter(Mandatory=$true)][string]$Engine)
$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
$runtime=(Resolve-Path -LiteralPath $Engine).Path
$console=$runtime.Replace('_win64.exe','_win64_console.exe')
if (-not ((& $console --version) -match '^4\.7\.2\.')) { throw 'Godot 4.7.2 required' }
$dest=Join-Path $PSScriptRoot 'builds\release\lingban-harbor'
if (Test-Path -LiteralPath $dest) { throw 'Use a clean checkout or a fresh output folder' }
& $console --headless --path game --script pack.gd
if ($LASTEXITCODE -ne 0) { throw 'PCK build failed' }
New-Item -ItemType Directory -Path "$dest\bin" | Out-Null
Copy-Item -LiteralPath $runtime -Destination "$dest\bin\LingbanRuntime.exe"
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /target:winexe /reference:System.Windows.Forms.dll "/out:$dest\Lingban.exe" game\Launcher.cs
if ($LASTEXITCODE -ne 0) { throw 'Launcher compile failed' }
Copy-Item -LiteralPath 'PLAY.txt' -Destination $dest
Compress-Archive -LiteralPath $dest -DestinationPath 'builds\release\Lingban-Windows-0.11-internal.zip'
Get-FileHash 'builds\release\Lingban-Windows-0.11-internal.zip'
