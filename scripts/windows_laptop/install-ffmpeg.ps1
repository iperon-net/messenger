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
$zip = Join-Path $env:TEMP "ffmpeg-release-essentials.zip"
$urls = @("https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip", "https://github.com/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl.zip")
$ok = $false
foreach ($u in $urls) {
  try {
    "downloading $u"
    $sw = [Diagnostics.Stopwatch]::StartNew()
    Invoke-WebRequest -Uri $u -OutFile $zip -UseBasicParsing -UserAgent "curl/8.0" -TimeoutSec 900
    "downloaded {0:N0} MB in {1:N0} s" -f ((Get-Item $zip).Length / 1MB), $sw.Elapsed.TotalSeconds
    $ok = $true
    break
  } catch { "failed: " + $_.Exception.Message }
}
if (-not $ok) { throw "all downloads failed" }
Expand-Archive -Path $zip -DestinationPath $dir -Force
$found = Get-ChildItem $dir -Recurse -Filter ffmpeg.exe | Select-Object -First 1
if (-not $found) { throw "ffmpeg.exe not found after extract" }
New-Item -ItemType Directory -Path (Split-Path $exe) -Force | Out-Null
Copy-Item $found.FullName $exe
Remove-Item $zip -Force
& $exe -hide_banner -version | Select-Object -First 1
& $exe -hide_banner -filters 2>&1 | Select-String "ddagrab"
