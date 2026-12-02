
$ErrorActionPreference = 'Continue'
$tools = 'D:\1\wuxia-demo\.tools'
$env:TEMP = "$tools\tmp"; $env:TMP = $env:TEMP
New-Item -ItemType Directory -Force $env:TEMP | Out-Null
$yt = "$tools\yt-dlp.exe"
$ff = 'C:\Users\zq300\ffmpeg\bin\ffmpeg.exe'

$pairs = @(
  @('ip_chuanqi', '热血传奇 登录音乐 经典'),
  @('ip_wow', 'World of Warcraft Invincible soundtrack'),
  @('ip_sanguo', '三国演义 滚滚长江东逝水 片头曲'),
  @('ip_huoying', 'Naruto 哀与悲 配乐'),
  @('ip_doupo', '斗破苍穹 动画 主题曲'),
  @('ip_xianjian', '仙剑奇侠传 蝶恋'),
  @('ip_yuanshen', '原神 璃月 主题曲'),
  @('ip_baokemeng', '宝可梦 主题曲 目标是宝可梦大师'),
  @('ip_youxiwang', '游戏王 热き决闘者たち'),
  @('ip_jojo', 'JOJO il vento d''oro')
)

foreach ($p in $pairs) {
  $sid = $p[0]; $q = $p[1]
  $raw = "$tools\bgm_raw\$sid"
  New-Item -ItemType Directory -Force $raw | Out-Null
  Write-Output "=== $sid : $q ==="
  & $yt --no-playlist -f 'bestaudio/best' -o "$raw\%(title).60s.%(ext)s" "ytsearch1:$q" 2>&1 | Select-Object -Last 2 | Out-String | Write-Output
  $f = Get-ChildItem $raw -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if ($null -eq $f) { Write-Output "MISS $sid"; continue }
  $outDir = "D:\1\wuxia-demo\assets\series\$sid"
  New-Item -ItemType Directory -Force $outDir | Out-Null
  & $ff -y -i $f.FullName -t 15 -af "afade=t=in:d=0.4,afade=t=out:st=14.2:d=0.8,loudnorm=I=-14:TP=-1.5:LRA=11" -c:a libvorbis -q:a 5 "$outDir\main.ogg" 2>&1 | Out-Null
  if (Test-Path "$outDir\main.ogg") { Write-Output ("OK $sid " + (Get-Item "$outDir\main.ogg").Length) } else { Write-Output "FAIL $sid" }
}
Write-Output 'DONE'
