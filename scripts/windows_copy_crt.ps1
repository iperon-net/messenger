# Копирует app-local VC++ runtime (msvcp140, vcruntime140, vcruntime140_1) рядом
# с exe — оба job'а .github/workflows/windows.yaml. Flutter их не кладёт, а на
# чистой машине их нет — приложению нужен свой набор. Берём из установленной
# Visual Studio (vswhere); каталог набора ищем по шаблону: имя зависит от версии
# Visual Studio (на раннере сейчас VS 18 → Microsoft.VC145.CRT).
param(
  [string] $Destination = "build\windows\x64\runner\Release"
)

$ErrorActionPreference = "Stop"

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Redist.14.Latest -property installationPath
if (-not $vs) { throw "Visual Studio C++ redistributable not found" }
$crt = Get-ChildItem "$vs\VC\Redist\MSVC" -Recurse -Directory -Filter "Microsoft.VC*.CRT" |
  Where-Object { $_.Parent.Name -eq "x64" -and $_.Parent.Parent.Name -match "^\d" } |
  Sort-Object { [version]$_.Parent.Parent.Name } -Descending | Select-Object -First 1
if (-not $crt) { throw "x64 CRT directory not found under $vs\VC\Redist\MSVC" }
foreach ($dll in "msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll") {
  Copy-Item (Join-Path $crt.FullName $dll) $Destination
}
"VC++ runtime: $($crt.FullName) → $Destination"
