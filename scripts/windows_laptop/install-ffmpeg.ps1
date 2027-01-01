# Статический ffmpeg на ноутбук — для скриншотов через Desktop Duplication
# (launch.ps1; docs/plans/39-windows-client.md, шаг 5). Ставит в
# C:\iperon\tools\ffmpeg, качает один раз:
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\install-ffmpeg.ps1
$ErrorActionPreference = "Stop"
$dir = "C:\iperon\tools\ffmpeg"
$exe = Join-Path $dir "bin\ffmpeg.exe"
if (Test-Path $exe) { "already installed: $exe"; & $exe -hide_banner -version | Select-Object -First 1; exit 0 }
New-Item -ItemType Directory -Path $dir -Force | Out-Null
# Версия и SHA256 закреплены (как Inno Setup в windows.yaml): адрес
# …/release-essentials.zip отдаёт текущий релиз, то есть меняется со временем,
# а скачанное сразу запускается.
$zip = Join-Path $env:TEMP "ffmpeg-9.1-essentials_build.zip"
$url = "https://www.gyan.dev/ffmpeg/builds/packages/ffmpeg-9.1-essentials_build.zip"
$sha256 = "b9bbbb3acece000cbeec994f856649354e52c773807841e78908374b24d658fd"
try {
  "downloading $url"
  $sw = [Diagnostics.Stopwatch]::StartNew()
  Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing -UserAgent "curl/8.0" -TimeoutSec 900
  "downloaded {0:N0} MB in {1:N0} s" -f ((Get-Item $zip).Length / 1MB), $sw.Elapsed.TotalSeconds
} catch { throw "download failed: " + $_.Exception.Message }
$hash = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if ($hash -ne $sha256) { Remove-Item $zip -Force; throw "SHA256 mismatch: $hash (expected $sha256)" }
Expand-Archive -Path $zip -DestinationPath $dir -Force
$found = Get-ChildItem $dir -Recurse -Filter ffmpeg.exe | Select-Object -First 1
if (-not $found) { throw "ffmpeg.exe not found after extract" }
New-Item -ItemType Directory -Path (Split-Path $exe) -Force | Out-Null
Copy-Item $found.FullName $exe
Remove-Item $zip -Force
& $exe -hide_banner -version | Select-Object -First 1
& $exe -hide_banner -filters 2>&1 | Select-String "ddagrab"
