
$ErrorActionPreference = 'Continue'
$ff = 'C:\Users\zq300\ffmpeg\bin\ffmpeg.exe'
$base = 'D:\1\wuxia-demo\assets\series'
foreach ($d in Get-ChildItem $base -Directory) {
  $f = Join-Path $d.FullName 'main.ogg'
  if (-not (Test-Path $f)) { continue }
  $o = & $ff -i $f -af volumedetect -f null - 2>&1 | Out-String
  $m = [regex]::Match($o, 'mean_volume:\s*(-?\d+\.\d+)')
  if (-not $m.Success) { Write-Output ("SKIP " + $d.Name); continue }
  $mean = [double]$m.Groups[1].Value
  $gain = [math]::Round(-16.0 - $mean, 1)
  if ([math]::Abs($gain) -lt 0.5) { Write-Output ("OK " + $d.Name + " mean=" + $mean + " (no change)"); continue }
  $tmp = Join-Path $d.FullName 'main_tmp.ogg'
  & $ff -y -i $f -af "volume=$($gain)dB" -c:a libvorbis -q:a 5 $tmp 2>&1 | Out-Null
  if (Test-Path $tmp) { Move-Item -Force $tmp $f; Write-Output ("OK " + $d.Name + " mean=" + $mean + " gain=" + $gain) }
  else { Write-Output ("FAIL " + $d.Name) }
}
Write-Output 'DONE'
