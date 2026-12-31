# Распаковка ZIP-артефакта CI на ноутбуке в C:\iperon\builds\<Dir> — по SSH
# (docs/plans/39-windows-client.md, шаг 5):
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\install-build.ps1 -Zip C:\iperon\in\Iperon-windows-x64.zip -Dir dev-<run-id>
param([Parameter(Mandatory = $true)] [string] $Zip, [Parameter(Mandatory = $true)] [string] $Dir)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Path "C:\iperon\tools", "C:\iperon\out", "C:\iperon\builds", "C:\iperon\in" -Force | Out-Null
if (-not [IO.Path]::IsPathRooted($Dir)) { $Dir = Join-Path "C:\iperon\builds" $Dir }
if (Test-Path $Dir) { Remove-Item $Dir -Recurse -Force }
Expand-Archive -Path $Zip -DestinationPath $Dir
$files = Get-ChildItem $Dir -Recurse -File
"unzipped: {0} files, {1:N1} MB -> {2}" -f $files.Count, (($files | Measure-Object Length -Sum).Sum / 1MB), $Dir
$exe = Join-Path $Dir "Iperon.exe"
if (Test-Path $exe) {
  (Get-Item $exe).VersionInfo | ForEach-Object { "version: {0} / {1}" -f $_.FileVersion, $_.ProductVersion }
} else {
  "Iperon.exe not found (sample build?); exe: " + ((Get-ChildItem $Dir -Filter *.exe | Select-Object -First 1).Name)
}
