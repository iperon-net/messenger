# Inno Setup 6.7.4 на ноутбук — тот же файл и SHA256, что в windows.yaml
# (docs/plans/39-windows-client.md, шаг 6): чтобы компилировать Iperon.iss на
# ноутбуке (iss-compile.ps1) без прогона CI. Нужен сеанс с правами
# администратора (по SSH у администратора токен полный):
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\install-inno-setup.ps1
$ErrorActionPreference = "Stop"
$iscc = Get-ChildItem "${env:ProgramFiles(x86)}", "$env:ProgramFiles" -Directory -Filter "Inno Setup*" -ErrorAction SilentlyContinue |
  ForEach-Object { Join-Path $_.FullName "ISCC.exe" } | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) {
  New-Item -ItemType Directory -Path "C:\iperon\in" -Force | Out-Null
  $exe = "C:\iperon\in\innosetup-6.7.4.exe"
  if (-not (Test-Path $exe)) {
    Invoke-WebRequest -Uri "https://github.com/jrsoftware/issrc/releases/download/is-6_7_4/innosetup-6.7.4.exe" -OutFile $exe -UseBasicParsing -UserAgent "curl/8.0" -TimeoutSec 600
  }
  $hash = (Get-FileHash $exe -Algorithm SHA256).Hash.ToLower()
  if ($hash -ne "a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c") { throw "SHA256 mismatch: $hash" }
  $setup = Start-Process -FilePath $exe -ArgumentList "/VERYSILENT","/SUPPRESSMSGBOXES","/NORESTART","/SP-" -Wait -PassThru
  if ($setup.ExitCode -ne 0) { throw "inno setup install exit code $($setup.ExitCode)" }
  "inno setup install exit code: $($setup.ExitCode)"
  $iscc = Get-ChildItem "${env:ProgramFiles(x86)}", "$env:ProgramFiles" -Directory -Filter "Inno Setup*" |
    ForEach-Object { Join-Path $_.FullName "ISCC.exe" } | Where-Object { Test-Path $_ } | Select-Object -First 1
}
"ISCC: $iscc"
"languages: " + ((Get-ChildItem (Join-Path (Split-Path $iscc) "Languages") -Filter *.isl | Measure-Object).Count) + "; russian: " + (Test-Path (Join-Path (Split-Path $iscc) "Languages\Russian.isl"))
