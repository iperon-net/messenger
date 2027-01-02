# Распаковка ZIP-артефакта CI на ноутбуке в C:\iperon\builds\<Dir> — по SSH
# (docs/plans/39-windows-client.md, шаг 5):
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\install-build.ps1 -Zip C:\iperon\in\Iperon-windows-x64.zip -Dir dev-<run-id>
param([Parameter(Mandatory = $true)] [string] $Zip, [Parameter(Mandatory = $true)] [string] $Dir)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Path "C:\iperon\tools", "C:\iperon\out", "C:\iperon\builds", "C:\iperon\in" -Force | Out-Null
# Каталог сборки — только имя под C:\iperon\builds: старая сборка удаляется, и путь
# «..» или абсолютный не должен увести удаление куда-то ещё.
if ($Dir -match '[\\/:*?"<>|]' -or $Dir -eq "." -or $Dir -eq "..") { throw "Dir must be a plain directory name under C:\iperon\builds, got '$Dir'" }
$Dir = Join-Path "C:\iperon\builds" $Dir
# Распаковка — во временный каталог: не удалась — прежняя сборка остаётся на
# месте (потому удаляется только после распаковки).
$temp = "$Dir.new"
foreach ($old in @($temp, $Dir)) {
  if (Test-Path -LiteralPath $old) {
    if ((Get-Item -LiteralPath $old -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "$old is a link (reparse point): refusing to delete" }
  }
}
if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
Expand-Archive -Path $Zip -DestinationPath $temp
if (Test-Path -LiteralPath $Dir) { Remove-Item -LiteralPath $Dir -Recurse -Force }
Rename-Item -LiteralPath $temp -NewName (Split-Path $Dir -Leaf)
$files = Get-ChildItem $Dir -Recurse -File
"unzipped: {0} files, {1:N1} MB -> {2}" -f $files.Count, (($files | Measure-Object Length -Sum).Sum / 1MB), $Dir
$exe = Join-Path $Dir "Iperon.exe"
if (Test-Path $exe) {
  (Get-Item $exe).VersionInfo | ForEach-Object { "version: {0} / {1}" -f $_.FileVersion, $_.ProductVersion }
} else {
  "Iperon.exe not found (sample build?); exe: " + ((Get-ChildItem $Dir -Filter *.exe | Select-Object -First 1).Name)
}
