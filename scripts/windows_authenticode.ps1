# Подпись кода Authenticode (docs/plans/39-windows-client.md, шаг 18): без подписи
# SmartScreen при запуске скачанного файла показывает «Windows защитила ваш
# компьютер», с подписью — издателя. Подписываются exe и DLL сборки — до установщика,
# затем сам установщик (scripts/windows_release.sh). Шаг включается секретами
# workflow (WINDOWS_AUTHENTICODE_P12_BASE64, WINDOWS_AUTHENTICODE_PASSWORD); пока
# сертификата нет, он пропускается.
#
#   pwsh -NoProfile -File scripts/windows_authenticode.ps1 -PfxFile <сертификат.pfx> `
#     [-Password <пароль>] -Path <файл или каталог> [-Path …]
#
# В каталоге подписываются *.exe и *.dll верхнего уровня без действующей подписи
# (VC++ runtime подписан Microsoft — его не трогаем); файл — всегда. Каждая
# подпись проверяется signtool verify. Сервер меток времени иногда отвечает
# ошибкой — повтор до 5 раз (как codesign в scripts/macos_release.sh).
# Exit code 0 — всё подписано и проверено.
param(
  [Parameter(Mandatory = $true)] [string] $PfxFile,
  [string] $Password = "",
  [Parameter(Mandatory = $true)] [string[]] $Path,
  [string] $TimestampUrl = "http://timestamp.digicert.com"
)

$ErrorActionPreference = "Stop"

$pfx = (Resolve-Path $PfxFile).Path
# signtool — в Windows SDK (на раннере стоит): старшая версия каталога bin.
$kits = "${env:ProgramFiles(x86)}\Windows Kits\10\bin"
$signtool = Get-ChildItem $kits -Directory -ErrorAction SilentlyContinue |
  Where-Object { $_.Name -match "^\d+\.\d+\.\d+" } | Sort-Object { [version]$_.Name } -Descending |
  ForEach-Object { Join-Path $_.FullName "x64\signtool.exe" } | Where-Object { Test-Path $_ } |
  Select-Object -First 1
if (-not $signtool) { throw "signtool.exe not found under $kits" }

$files = @()
foreach ($item in $Path) {
  $resolved = (Resolve-Path $item).Path
  if (Test-Path $resolved -PathType Container) {
    $files += Get-ChildItem $resolved -File |
      Where-Object { $_.Extension -in ".exe", ".dll" -and (Get-AuthenticodeSignature $_.FullName).Status -ne "Valid" } |
      ForEach-Object { $_.FullName }
  } else {
    $files += $resolved
  }
}
if ($files.Count -eq 0) { "nothing to sign"; exit 0 }
"signing $($files.Count) files with $pfx"

for ($attempt = 1; ; $attempt++) {
  $arguments = @("sign", "/fd", "SHA256", "/td", "SHA256", "/tr", $TimestampUrl, "/f", $pfx)
  if ($Password) { $arguments += @("/p", $Password) }
  $arguments += $files
  & $signtool $arguments
  if ($LASTEXITCODE -eq 0) { break }
  if ($attempt -ge 5) { throw "signtool sign failed with code $LASTEXITCODE" }
  "signtool: attempt $attempt failed (code $LASTEXITCODE), retry in 30 s"
  Start-Sleep -Seconds 30
}

foreach ($file in $files) {
  & $signtool verify /pa $file | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "signtool verify failed for $file" }
}
"signed and verified: $($files.Count) files"
