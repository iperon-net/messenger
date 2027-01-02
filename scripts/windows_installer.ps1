# Сборка установщика Iperon в CI (docs/plans/39-windows-client.md, шаги 6 и 18):
# ставит Inno Setup закреплённой версии, компилирует windows/installer/Iperon.iss и
# сверяет версию в ресурсах полученного файла. Вызывает scripts/windows_release.sh
# (Git Bash на раннере). Exit code 0 — build\windows\installer\IperonSetup.exe готов.
#
#   pwsh -NoProfile -File scripts/windows_installer.ps1 -AppVersion "0.0.753+75301" `
#     -AppVersionNumber "0.0.753.1"
#
#   -AppVersion       "0.0.753+75301" — строка X.Y.Z+N, как в ресурсах PE приложения
#   -AppVersionNumber "0.0.753.1"     — числовая: N % 100 четвёртой частью
#                     (windows/runner/CMakeLists.txt)
#
# Inno Setup 6.7.4 — последний 6.x, под него написан Iperon.iss. Официальная
# загрузка jrsoftware.org/download.php/is.exe больше не существует (404): релизы
# выложены на GitHub (jrsoftware/issrc). SHA256 закреплён, чтобы в CI не приехала
# незаметно замена файла. Ставится в свой каталог ($InstallDir, имя — с версией):
# какой Inno Setup лежит на образе раннера и где — не важно, ISCC берём из него.
param(
  [Parameter(Mandatory = $true)] [string] $AppVersion,
  [Parameter(Mandatory = $true)] [string] $AppVersionNumber,
  [string] $InnoVersion = "6.7.4",
  [string] $InnoSha256 = "a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c",
  [string] $InstallDir = ""
)

$ErrorActionPreference = "Stop"

$root = Split-Path $PSScriptRoot
if (-not $InstallDir) {
  $temp = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [System.IO.Path]::GetTempPath() }
  $InstallDir = Join-Path $temp "InnoSetup-$InnoVersion"
}
$iscc = Join-Path $InstallDir "ISCC.exe"

if (-not (Test-Path $iscc)) {
  $url = "https://github.com/jrsoftware/issrc/releases/download/is-$($InnoVersion.Replace('.', '_'))/innosetup-$InnoVersion.exe"
  $setupExe = Join-Path ([System.IO.Path]::GetTempPath()) "innosetup-$InnoVersion.exe"
  "Inno Setup $InnoVersion from $url"
  curl.exe -fsSL -o $setupExe $url
  if ($LASTEXITCODE -ne 0) { throw "Inno Setup download failed with code $LASTEXITCODE" }
  $hash = (Get-FileHash $setupExe -Algorithm SHA256).Hash.ToLower()
  if ($hash -ne $InnoSha256) { throw "Inno Setup SHA256 mismatch: $hash" }
  $setup = Start-Process -FilePath $setupExe -ArgumentList "/VERYSILENT","/SUPPRESSMSGBOXES","/NORESTART","/SP-","/DIR=`"$InstallDir`"" -Wait -PassThru
  if ($setup.ExitCode -ne 0) { throw "Inno Setup install failed with code $($setup.ExitCode)" }
  Remove-Item $setupExe -Force
  if (-not (Test-Path $iscc)) { throw "ISCC.exe not found in $InstallDir after the install" }
}

$output = Join-Path $root "build\windows\installer\IperonSetup.exe"
if (Test-Path $output) { Remove-Item $output -Force }
& $iscc "/Qp" "/DMyAppVersion=$AppVersion" "/DMyAppVersionNumber=$AppVersionNumber" (Join-Path $root "windows\installer\Iperon.iss")
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with code $LASTEXITCODE" }
if (-not (Test-Path $output)) { throw "$output not found after ISCC" }

# Версия установщика — та же числовая (VersionInfoVersion в Iperon.iss), иначе в
# «Установка и удаление программ» и в обновлении оказалась бы другая.
$info = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($output)
$numeric = "$($info.FileMajorPart).$($info.FileMinorPart).$($info.FileBuildPart).$($info.FilePrivatePart)"
if ($numeric -ne $AppVersionNumber) { throw "IperonSetup.exe version '$numeric', expected '$AppVersionNumber'" }
# Строки ресурсов Inno Setup записывает полями фиксированной длины — с пробелами
# до конца поля.
if ($info.ProductName.Trim() -ne "Iperon") { throw "IperonSetup.exe ProductName '$($info.ProductName.Trim())', expected 'Iperon'" }
"{0}  {1:N1} MB  version {2}" -f $output, ((Get-Item $output).Length / 1MB), $numeric
