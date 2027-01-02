# Проверка сжатия видео перед отправкой (docs/plans/39-windows-client.md, шаг 16):
# харнесс video-harness.exe (scripts/windows_laptop/harness — те же исходники,
# что в раннере) командой compress — то же, что канал net.iperon.messenger/video
# делает по методу compress: перекодирование в H.264 + AAC (MP4) с уменьшением
# по короткой стороне, ограничением частоты кадров, обрезкой, склейкой,
# кадрированием, поворотом, зеркалом и без звука; прогресс и отмена. Ролики —
# шага 15 (check-video-prepare.ps1 генерирует их в C:\iperon\out\video-samples),
# ролик без B-кадров (второй в склейке) сценарий делает сам. Каждый результат —
# ffprobe; кадрирование, поворот и зеркало — против ffmpeg (PSNR); цвета полос
# перекодированного ролика — против исходника; первый кадр обрезки — JPEG
# (таймкод в кадре должен быть 00:00:02.000).
#
# Окно не нужно — работает и прямо в сеансе SSH, и через run-in-session.ps1:
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\check-video-compress.ps1 `
#     -StatusFile C:\iperon\out\video-compress\status.txt
param(
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [string] $Harness = "C:\iperon\tools\video-harness.exe",
  [string] $Ffmpeg = "C:\iperon\tools\ffmpeg\bin\ffmpeg.exe",
  [string] $Samples = "C:\iperon\out\video-samples"
)
$ErrorActionPreference = "Continue"
$L = New-Object System.Collections.Generic.List[string]
$L.Add((Get-Date).ToString("HH:mm:ss"))
$OutDir = Split-Path $StatusFile
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
if (-not (Test-Path $Samples)) { New-Item -ItemType Directory -Force -Path $Samples | Out-Null }
$Probe = Join-Path (Split-Path $Ffmpeg) "ffprobe.exe"
function Sample($name) {
  $file = Join-Path $Samples $name
  if (Test-Path $file) { return $file }
  return $null
}
function Bars($file) {
  # Шесть цветных полос testsrc2 (кадр на 1 с): средние Y/U/V каждой.
  $values = @()
  foreach ($x in 33, 140, 247, 353, 460, 567) {
    $stats = & $Ffmpeg -hide_banner -ss 1 -i $file -frames:v 1 -vf "select=eq(n\,0),crop=40:40:$($x):70,signalstats,metadata=print" -f null - 2>&1 | ForEach-Object { "$_" } | Select-String "YAVG|UAVG|VAVG"
    $values += (($stats | ForEach-Object { ($_ -split "=")[1] }) -join "/")
  }
  return ($values -join " ")
}

$h264 = Sample "h264.mp4"
$hd = Sample "1080p.mp4"
$rot = Sample "rot90.mp4"
$hevc = Sample "hevc.mp4"
# Без B-кадров (8 с): второй ролик склейки.
$nobf = Sample "nobf.mp4"
if (-not $nobf) {
  $nobf = Join-Path $Samples "nobf.mp4"
  $t = & $Ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc2=size=640x360:rate=30" -f lavfi -i "sine=frequency=440" -t 8 -c:v libx264 -bf 0 -pix_fmt yuv420p -c:a aac $nobf 2>&1
  $L.Add("make nobf.mp4 : ffmpeg exit ${LASTEXITCODE} " + ("$t".Substring(0, [Math]::Min(200, ("$t").Length))))
}
$cases = @(
  # Перекодирование без изменений: 640×360, звук остаётся.
  @{ Name = "plain"; Clip = $h264; Extra = @("--short-side", "720", "--bitrate", "800000", "--max-fps", "30") },
  # 1080p → 720p и то же с ограничением до 15 к/с.
  @{ Name = "hd720"; Clip = $hd; Extra = @("--short-side", "720", "--bitrate", "2500000", "--max-fps", "30") },
  @{ Name = "fps15"; Clip = $hd; Extra = @("--short-side", "720", "--bitrate", "2500000", "--max-fps", "15") },
  # Обрезка 2–6 с со звуком и без звука: 120 кадров.
  @{ Name = "cut"; Clip = $h264; Extra = @("--short-side", "720", "--bitrate", "800000", "--start", "2000", "--end", "6000") },
  @{ Name = "cut-mute"; Clip = $h264; Extra = @("--short-side", "720", "--bitrate", "800000", "--start", "2000", "--end", "6000", "--mute") },
  # Склейка двух роликов (16 с) и обрезка через границу склейки (6–10 с: по 2 с из каждого).
  @{ Name = "join"; Clip = $h264; Extra = @("--short-side", "720", "--bitrate", "800000", "--join", $nobf) },
  @{ Name = "cut-join"; Clip = $h264; Extra = @("--short-side", "720", "--bitrate", "800000", "--join", $nobf, "--start", "6000", "--end", "10000") },
  # Кадрирование (правая нижняя четверть), зеркало, поворот на 90° — по одному…
  @{ Name = "crop"; Clip = $h264; Extra = @("--short-side", "720", "--bitrate", "2500000", "--crop", "0.5,0.5,0.5,0.5") },
  @{ Name = "mirror"; Clip = $h264; Extra = @("--short-side", "720", "--bitrate", "2500000", "--mirror") },
  @{ Name = "rotate"; Clip = $h264; Extra = @("--short-side", "720", "--bitrate", "2500000", "--rotation", "90") },
  # …и вместе: центральная половина портретного ролика (с поворотом в метаданных).
  @{ Name = "reframe"; Clip = $rot; Extra = @("--short-side", "720", "--bitrate", "2500000", "--crop", "0.25,0.25,0.5,0.5", "--rotation", "90", "--mirror") },
  # HEVC без системного декодера — честный отказ (с декодером перекодируется).
  @{ Name = "hevc"; Clip = $hevc; Extra = @("--short-side", "720", "--bitrate", "2500000") },
  # Отмена через 500 мс: «cancelled», файла нет.
  @{ Name = "cancel"; Clip = $hd; Extra = @("--short-side", "720", "--bitrate", "2500000", "--cancel-after", "500") }
)
# Ожидания — проверки: перекодированные случаи дают файл и код 0, отмена — код
# без файла; HEVC — сведений ради (без системного декодера честный отказ, с
# ним перекодируется). Последняя строка «failed N, done», код выхода 1 при провале.
$script:failed = 0
function Check([bool] $ok, [string] $what) { if ($ok) { $L.Add("    ok: $what") } else { $script:failed++; $L.Add("    FAIL: $what") } }
foreach ($case in $cases) {
  $name = $case.Name
  $clip = $case.Clip
  $extra = $case.Extra
  if (-not $clip) { $L.Add("--- " + $name + ": no sample (check-video-prepare.ps1)"); continue }
  $out = Join-Path $OutDir ($name + ".mp4")
  if (Test-Path $out) { Remove-Item $out -Force }
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $lines = @(& $Harness compress $out $clip @extra 2>&1 | ForEach-Object { "$_" })
  $code = $LASTEXITCODE
  $ms = $sw.ElapsedMilliseconds
  $progress = @($lines | Where-Object { $_ -like "progress *" })
  $L.Add("--- " + $name + " (" + ($extra -join " ") + "): exit $code, $ms ms, " + $progress.Count + " progress events, last: " + ($progress | Select-Object -Last 1))
  $lines | Where-Object { $_ -notlike "progress *" } | ForEach-Object { $L.Add("    $_") }
  if ($name -eq "cancel") {
    Check ($code -ne 0 -and -not (Test-Path $out) -and ($lines -join "`n") -match "cancelled") "cancel: cancelled, no file (exit $code)"
  } elseif ($name -ne "hevc") {
    Check ($code -eq 0 -and (Test-Path $out)) "${name}: file written (exit $code)"
  }
  if (Test-Path $out) {
    $L.Add("    file: " + (Get-Item $out).Length + " B")
    & $Probe -v error -show_entries "stream=codec_type,codec_name,width,height,avg_frame_rate,bit_rate,duration,nb_frames,sample_rate,channels:format=duration,bit_rate" -of default=nw=1 $out 2>&1 | Where-Object { "$_" -ne "" } | ForEach-Object { $L.Add("    " + $_) }
  } else {
    $L.Add("    file: none")
  }
}
$cut = Join-Path $OutDir "cut.mp4"
if (Test-Path $cut) {
  $first = Join-Path $OutDir "cut-first.jpg"
  & $Ffmpeg -hide_banner -loglevel error -y -i $cut -frames:v 1 -q:v 2 $first 2>&1 | ForEach-Object { $L.Add("cut-first.jpg: $_") }
  # Сверить на глаз: таймкод в кадре должен быть 00:00:02.000.
  if (Test-Path $first) { $L.Add("cut-first.jpg: " + (Get-Item $first).Length + " B") }
}
$reframe = Join-Path $OutDir "reframe.mp4"
if ((Test-Path $reframe) -and $rot) {
  # Эталон — ffmpeg с тем же порядком, что на iOS (зеркало раньше поворота),
  # кадр того же номера (60): кадрирование → зеркало → поворот на 90°. Ожидание:
  # PSNR по яркости около 26 дБ — при совпадающей геометрии остаётся разница
  # цветовых превращений (RGB32 читателя → NV12 против NV12 декодера ffmpeg) и
  # ресемплинга поворота; ниже 20 дБ — кадр расходится, смотреть глазами.
  $psnr = & $Ffmpeg -hide_banner -i $reframe -i $rot -frames:v 1 -lavfi "[0:v]select='eq(n,60)',settb=AVTB[main];[1:v]select='eq(n,60)',crop=iw*0.5:ih*0.5:iw*0.25:ih*0.25,hflip,rotate=PI/2:ow=ih:oh=iw,settb=AVTB[ref];[main][ref]psnr" -f null - 2>&1 | ForEach-Object { "$_" } | Select-String "PSNR y"
  $figure = ($psnr | Select-Object -First 1)
  if ($figure) { $figure = ($figure -split "PSNR ")[-1] }
  $L.Add("reframe vs ffmpeg (PSNR, кадр 60): " + $figure)
}
$plain = Join-Path $OutDir "plain.mp4"
if ((Test-Path $plain) -and $h264) {
  $L.Add("bars (Y/U/V шести полос, кадр на 1 с) source: " + (Bars $h264))
  $L.Add("bars (Y/U/V шести полос, кадр на 1 с) plain:   " + (Bars $plain))
}
# Детерминизм: тот же портретный ролик (360 — ширина, у которой шаг строк буфера
# читателя не равен шагу медиатипа; неверный шаг вносил в кадр мусор, и файл
# менялся от прогона к прогону) той же командой дважды: элементарные потоки
# побайтово совпадают, размер файла тот же (весь файл различается лишь временем
# создания в mvhd). Другой размер или хеш — кадр на входе кодировщика нестабилен.
if ($rot) {
  $first = Join-Path $OutDir "again1.mp4"
  $second = Join-Path $OutDir "again2.mp4"
  $hashes = @(); $sizes = @()
  foreach ($again in $first, $second) {
    if (Test-Path $again) { Remove-Item $again -Force }
    & $Harness compress $again $rot --short-side 720 --bitrate 2500000 --mute 2>&1 | Out-Null
    $sizes += (Get-Item $again).Length
    $hashes += (& $Ffmpeg -v error -i $again -map 0:v -c copy -f hash -hash md5 - 2>&1 | ForEach-Object { "$_" })
  }
  $same = if ($hashes[0] -eq $hashes[1] -and $sizes[0] -eq $sizes[1]) { "same" } else { "DIFFERENT" }
  $L.Add("determinism (rot90 twice): " + $same + " " + ($sizes -join " / ") + " B, video " + ($hashes -join " / "))
  if ($same -ne "same") { $script:failed++; $L.Add("FAIL: determinism (rot90 twice): DIFFERENT") } else { $L.Add("ok: determinism (rot90 twice): same") }
}
$L.Add("failed $($script:failed), done")
$L | Set-Content -Path $StatusFile -Encoding UTF8
if ($script:failed) { exit 1 }
