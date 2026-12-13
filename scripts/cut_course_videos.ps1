# 课程录像无损批量切割脚本（Windows PowerShell）
# 原理：ffmpeg -c copy，只复制数据流，不重新编码，画质零损失，速度极快
# 切点会落在最近的关键帧上，和 LosslessCut 一样；要精确到帧请用 LosslessCut 的 Smart Cut
#
# 用法：
# 1. 把 ffmpeg.exe 的路径填到下面 $ffmpeg 一行
#    - 如果装了 LosslessCut，它的目录里就自带 ffmpeg.exe，例如：
#      C:\LosslessCut\ffmpeg.exe
#    - 或者把 ffmpeg 加入系统 PATH 后，这里直接写 "ffmpeg"
# 2. 把要切的视频和本脚本放在同一个文件夹，或修改 $inputDir
# 3. 编辑 cuts.csv（和本脚本放一起），每行一个片段：
#    File,Start,End,Output
#    Lesson01.mp4,00:00:00,00:10:00,Lesson01_part01.mp4
#    Lesson01.mp4,00:10:00,00:25:30,Lesson01_part02.mp4
#    时间格式：HH:MM:SS
# 4. 右键本脚本 -> 使用 PowerShell 运行，或在 PowerShell 里执行：
#    .\cut_course_videos.ps1
# 5. 输出在 output 文件夹里，原文件不会被改动

$ffmpeg = "ffmpeg"   # 改成你的 ffmpeg.exe 完整路径，例如 "C:\LosslessCut\ffmpeg.exe"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$csvPath = Join-Path $scriptDir "cuts.csv"
$outDir = Join-Path $scriptDir "output"

if (-not (Test-Path $csvPath)) {
    Write-Host "找不到 cuts.csv，请先在脚本同目录下创建 cuts.csv" -ForegroundColor Red
    Write-Host "示例内容："
    Write-Host "File,Start,End,Output"
    Write-Host "Lesson01.mp4,00:00:00,00:10:00,Lesson01_part01.mp4"
    exit 1
}

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$rows = Import-Csv -Path $csvPath
foreach ($row in $rows) {
    $inputFile = Join-Path $scriptDir $row.File
    $outputFile = Join-Path $outDir $row.Output
    if (-not (Test-Path $inputFile)) {
        Write-Host "跳过，找不到文件：$($row.File)" -ForegroundColor Yellow
        continue
    }
    Write-Host "切割：$($row.File) $($row.Start) -> $($row.End) => $($row.Output)"
    # -ss 在 -i 之前：按关键帧快速定位，适合无损复制
    # -c copy：视频和音频都不重编码
    # -avoid_negative_ts make_zero：避免时间戳错位
    & $ffmpeg -y -ss $row.Start -to $row.End -i $inputFile -c copy -avoid_negative_ts make_zero $outputFile
    if ($LASTEXITCODE -eq 0) {
        Write-Host "完成：$($row.Output)" -ForegroundColor Green
    } else {
        Write-Host "失败：$($row.Output)，请检查时间格式和文件名" -ForegroundColor Red
    }
}

Write-Host "全部完成，输出在 output 文件夹"
