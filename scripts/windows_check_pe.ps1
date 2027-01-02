# Проверка сборки перед установщиком (docs/plans/39-windows-client.md, шаг 18):
# все PE-файлы рядом с приложением — x64 (x86-версия DLL рядом с x64-exe падает
# при загрузке, а не при сборке), версия Iperon.exe в ресурсах совпадает с
# ожидаемой — строка X.Y.Z+N (её читает package_info_plus) и числовая
# X.Y.Z.<N % 100> (windows/runner/CMakeLists.txt), — нужные DLL на месте.
# Вызывает scripts/windows_release.sh (Git Bash на раннере). Exit code 0 — пройдено.
#
#   pwsh -NoProfile -File scripts/windows_check_pe.ps1 -Dir build\windows\x64\runner\Release `
#     -Version "0.0.753+75301" -NumericVersion "0.0.753.1"

param(
  [Parameter(Mandatory = $true)] [string] $Dir,
  [Parameter(Mandatory = $true)] [string] $Version,
  [Parameter(Mandatory = $true)] [string] $NumericVersion
)

$ErrorActionPreference = "Stop"

$dir = (Resolve-Path $Dir).Path
foreach ($required in "Iperon.exe", "flutter_windows.dll", "msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll", "WinSparkle.dll") {
  if (-not (Test-Path (Join-Path $dir $required))) { throw "missing $required in $dir" }
}

# Машина в заголовке PE (смещение — в e_lfanew): 0x8664 — x64, 0x014c — x86.
# Не PE (нет заголовка MZ, поля или сигнатуры PE\0\0) — 0. Читаются только
# заголовки: весь файл (flutter_windows.dll — десятки МБ) в память не грузится.
function Get-PeMachine([string] $Path) {
  $stream = [System.IO.File]::OpenRead($Path)
  try {
    $head = [byte[]]::new(0x40)
    if ($stream.Read($head, 0, 0x40) -lt 0x40 -or $head[0] -ne 0x4D -or $head[1] -ne 0x5A) { return 0 }
    $header = [BitConverter]::ToInt32($head, 0x3C)
    if ($header -le 0 -or $header + 6 -gt $stream.Length) { return 0 }
    $stream.Position = $header
    $pe = [byte[]]::new(6)
    if ($stream.Read($pe, 0, 6) -lt 6) { return 0 }
    if ($pe[0] -ne 0x50 -or $pe[1] -ne 0x45 -or $pe[2] -ne 0 -or $pe[3] -ne 0) { return 0 }
    return [BitConverter]::ToUInt16($pe, 4)
  } finally {
    $stream.Dispose()
  }
}

$files = Get-ChildItem $dir -File | Where-Object { $_.Extension -in ".exe", ".dll" }
foreach ($file in $files) {
  $machine = Get-PeMachine $file.FullName
  if ($machine -ne 0x8664) {
    throw ("{0}: machine 0x{1:x4}, expected x64 (0x8664)" -f $file.Name, $machine)
  }
}
"{0} PE files, all x64" -f $files.Count

# Строковая версия — из таблицы строк ресурсов, числовая — из VS_FIXEDFILEINFO.
$info = [System.Diagnostics.FileVersionInfo]::GetVersionInfo((Join-Path $dir "Iperon.exe"))
foreach ($field in "FileVersion", "ProductVersion") {
  if ($info.$field -ne $Version) { throw "Iperon.exe $field '$($info.$field)', expected '$Version'" }
}
$numeric = "$($info.FileMajorPart).$($info.FileMinorPart).$($info.FileBuildPart).$($info.FilePrivatePart)"
if ($numeric -ne $NumericVersion) { throw "Iperon.exe numeric version '$numeric', expected '$NumericVersion'" }
"Iperon.exe: $Version ($numeric)"
