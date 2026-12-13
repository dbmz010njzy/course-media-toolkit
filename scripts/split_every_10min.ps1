# 课程录像按时间平均分段（Windows PowerShell）—— 不用填 cuts.csv
# 原理：ffmpeg -c copy，只复制数据流，不重新编码，画质零损失
# 切点会落在最近的关键帧上，和 LosslessCut 一样；要精确到帧请用 LosslessCut 的 Smart Cut 单独处理
#
# 用法：
# 1. 把 ffmpeg.exe 的路径填到下面 $ffmpeg 一行
#    - 如果装了 LosslessCut，它的目录里就自带 ffmpeg.exe，例如：
#      "C:\LosslessCut\ffmpeg.exe"
#    - 或者把 ffmpeg 加入系统 PATH 后，这里直接写 "ffmpeg"
# 2. 把本脚本和课程视频放在同一个文件夹
# 3. 右键本脚本 -> 使用 PowerShell 运行，或在 PowerShell 里执行：
#    .\split_every_10min.ps1
# 4. 输出在 output 文件夹里，原文件不会被改动
#    例如 Lesson01.mp4 -> output\Lesson01_part001.mp4、Lesson01_part002.mp4 ……
#
# 改每段长度：只改下面 $segmentSeconds 一行，600 = 10 分钟，900 = 15 分钟

$ffmpeg = "ffmpeg"   # 改成你的 ffmpeg.exe 完整路径，例如 "C:\LosslessCut\ffmpeg.exe"
$segmentSeconds = 600
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$outDir = Join-Path $scriptDir "output"

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$videos = Get-ChildItem -Path $scriptDir -File | Where-Object { $_.Extension -match '^\.(mp4|mkv|mov)$' }
if ($videos.Count -eq 0) {
    Write-Host "这个文件夹里没有找到 mp4 / mkv / mov 视频" -ForegroundColor Yellow
    exit 1
}

foreach ($video in $videos) {
    $base = [System.IO.Path]::GetFileNameWithoutExtension($video.Name)
    $ext = $video.Extension
    $pattern = Join-Path $outDir "$($base)_part%03d$ext"
    Write-Host "分段：$($video.Name)，每段 $segmentSeconds 秒 => $pattern"
    & $ffmpeg -y -i $video.FullName -c copy -map 0 -segment_time $segmentSeconds -f segment -reset_timestamps 1 $pattern
    if ($LASTEXITCODE -eq 0) {
        Write-Host "完成：$base" -ForegroundColor Green
    } else {
        Write-Host "失败：$($video.Name)，请检查 ffmpeg 路径" -ForegroundColor Red
    }
}

Write-Host "全部完成，输出在 output 文件夹"
