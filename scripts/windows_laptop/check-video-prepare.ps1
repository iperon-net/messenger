# Проверка чтения видео перед отправкой (docs/plans/39-windows-client.md, шаг 15):
# харнесс video-harness.exe (scripts/windows_laptop/harness — те же исходники,
# что в раннере) по тем же командам, что канал net.iperon.messenger/video:
# `info` (свойства и кадр-превью) и `frames` (лента редактора). Ролики
# генерирует ffmpeg ноутбука в C:\iperon\out\video-samples (testsrc2 с
# таймкодом в кадре — превью видно, каким моментом оно снято): H.264, HEVC,
# поворот 90°, 1920×1080. Отражение (фронталка iPhone: поворот и зеркало в
# матрице потока) ffmpeg 9.1 сгенерировать не даёт — проверить на реальном файле.
#
# Окно не нужно — работает и прямо в сеансе SSH, и через run-in-session.ps1:
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\check-video-prepare.ps1 `
#     -StatusFile C:\iperon\out\video-prepare\status.txt
param(
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [string] $Harness = "C:\iperon\tools\video-harness.exe",
  [string] $Ffmpeg = "C:\iperon\tools\ffmpeg\bin\ffmpeg.exe",
  [string] $Samples = "C:\iperon\out\video-samples"
)
$ErrorActionPreference = "Continue"
$L = New-Object System.Collections.Generic.List[string]
$L.Add((Get-Date).ToString("HH:mm:ss"))
$os = Get-CimInstance Win32_OperatingSystem
$L.Add($os.Caption + " build " + $os.BuildNumber)
$L.Add("HEVC extension: " + (@(Get-AppxPackage -Name *HEVCVideoExtension* -ErrorAction SilentlyContinue) | ForEach-Object { $_.Name + " " + $_.Version } | Out-String).Trim())
if (-not (Test-Path $Samples)) { New-Item -ItemType Directory -Force -Path $Samples | Out-Null }
function Make($name, $inputExtra, $size) {
  $file = Join-Path $Samples $name
  if (Test-Path $file) { return $file }
  # display_rotation — входная опция: поворот попадает в матрицу потока
  # (tkhd), картинка в кадре та же.
  $t = & $Ffmpeg -hide_banner -loglevel error -y @inputExtra -f lavfi -i "testsrc2=size=$size`:rate=30" -f lavfi -i "sine=frequency=440" -t 8 -c:v libx264 -pix_fmt yuv420p -c:a aac $file 2>&1
  $script:L.Add("make $name : ffmpeg exit ${LASTEXITCODE} " + ("$t".Substring(0, [Math]::Min(200, ("$t").Length))))
  return $file
}
$h264 = Make "h264.mp4" @() "640x360"
$rot90 = Make "rot90.mp4" @("-display_rotation", "90") "640x360"
$hd = Join-Path $Samples "1080p.mp4"
if (-not (Test-Path $hd)) {
  $t = & $Ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc2=size=1920x1080:rate=30" -f lavfi -i "sine=frequency=440" -t 8 -c:v libx264 -pix_fmt yuv420p -c:a aac $hd 2>&1
  $L.Add("make 1080p.mp4 : ffmpeg exit ${LASTEXITCODE} " + ("$t".Substring(0, [Math]::Min(200, ("$t").Length))))
}
$hevc = Join-Path $Samples "hevc.mp4"
if (-not (Test-Path $hevc)) {
  $t = & $Ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc2=size=640x360:rate=30" -f lavfi -i "sine=frequency=440" -t 8 -c:v libx265 -pix_fmt yuv420p -c:a aac $hevc 2>&1
  $L.Add("make hevc.mp4 : ffmpeg exit ${LASTEXITCODE} " + ("$t".Substring(0, [Math]::Min(200, ("$t").Length))))
}
$out = Split-Path $StatusFile
if (-not (Test-Path $out)) { New-Item -ItemType Directory -Force -Path $out | Out-Null }
# Ожидания — проверки: код харнеса, ответ без «error», обложка записана (файл
# есть); HEVC — сведений ради: без системного декодера честный thumbError.
$script:failed = 0
function Check([bool] $ok, [string] $what) { if ($ok) { $L.Add("ok: $what") } else { $script:failed++; $L.Add("FAIL: $what") } }
function Info($file, $thumb, $at, $side, [bool] $mustWork = $true) {
  $name = [IO.Path]::GetFileName($file)
  if (Test-Path $thumb) { Remove-Item $thumb -Force }
  $lines = @(& $Harness info $file $thumb $at $side 2>&1 | ForEach-Object { "$_" })
  $code = $LASTEXITCODE
  $L.Add("--- info $name at=$at side=$side")
  $lines | ForEach-Object { $L.Add("  $_") }
  if (Test-Path $thumb) { $L.Add("  thumb bytes: " + (Get-Item $thumb).Length) }
  $text = $lines -join "`n"
  if ($mustWork) {
    Check ($code -eq 0 -and $text -notmatch "error" -and $text -match "thumb ok" -and (Test-Path $thumb)) "info $name at=$at side=${side}: properties and thumbnail (exit $code)"
  }
}
foreach ($file in $h264, $rot90, $hd, $hevc) {
  if (Test-Path $file) {
    $thumb = Join-Path $out ("thumb-" + [IO.Path]::GetFileNameWithoutExtension($file) + ".jpg")
    Info $file $thumb 0 320 ($file -ne $hevc)
  } else {
    $L.Add("--- " + [IO.Path]::GetFileName($file) + ": no sample")
  }
}
# Обложка из редактора — ровно кадр на 3-й секунде (таймкод в кадре 00:00:03).
Info $h264 (Join-Path $out "thumb-at3s.jpg") 3000 320
# Крупнее для кадрирования (Dart просит до 1280) и маленький кадр.
Info $hd (Join-Path $out "thumb-1280.jpg") 0 1280
Info $h264 (Join-Path $out "thumb-64.jpg") 0 64
# Лента редактора: 10 кадров по 160 — кадры по возрастанию читаются подряд.
$prefix = Join-Path $out "frame"
Get-ChildItem (Join-Path $out "frame_*.jpg") -ErrorAction SilentlyContinue | Remove-Item -Force
$L.Add("--- frames h264.mp4 count=10 side=160")
& $Harness frames $h264 10 160 $prefix 2>&1 | ForEach-Object { $L.Add("  $_") }
$frameCode = $LASTEXITCODE
$frames = @(Get-ChildItem (Join-Path $out "frame_*.jpg") -ErrorAction SilentlyContinue)
$frames | ForEach-Object { $L.Add("  " + $_.Name + ": " + $_.Length + " B") }
Check ($frameCode -eq 0 -and $frames.Count -eq 10) "frames: 10 files written (exit $frameCode, $($frames.Count) files)"
$L.Add("failed $($script:failed), done")
$L | Set-Content -Path $StatusFile -Encoding UTF8
if ($script:failed) { exit 1 }
