$ErrorActionPreference = 'Continue'
$ffmpeg = "D:\tools\ffmpeg\ffmpeg-9.1-essentials_build\bin\ffmpeg.exe"
$ffprobe = "D:\tools\ffmpeg\ffmpeg-9.1-essentials_build\bin\ffprobe.exe"
$docsDir = "d:\Projects\sales-management\mobile\docs"
$workDir = "$docsDir\_video_work"
New-Item -ItemType Directory -Force -Path $workDir | Out-Null

$timeline = Get-Content "$docsDir\demo_timeline.json" -Raw | ConvertFrom-Json

# 1. Concatenate clip1, clip2, clip3 cleanly
$concatList = "$workDir\clips.txt"
@(
  "file '$($docsDir -replace '\\','/')/clip1.mp4'"
  "file '$($docsDir -replace '\\','/')/clip2.mp4'"
  "file '$($docsDir -replace '\\','/')/clip3.mp4'"
) | Set-Content -Path $concatList -Encoding ASCII

$rawMerged = "$workDir\raw_merged.mp4"
& $ffmpeg -y -f concat -safe 0 -i $concatList -c:v libx264 -preset fast -crf 20 -pix_fmt yuv420p -r 30 $rawMerged

$durStr = (& $ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 $rawMerged).Trim()
$totalDur = [double]$durStr
Write-Host "Merged video duration: $totalDur s"

# 2. Generate SAPI5 TTS voiceover segments + SRT subtitles
Add-Type -AssemblyName System.Speech
$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
$voices = $synth.GetInstalledVoices() | ForEach-Object { $_.VoiceInfo.Name }
if ($voices -contains "Microsoft Zira Desktop") {
  $synth.SelectVoice("Microsoft Zira Desktop")
}
$synth.Rate = 1
$synth.Volume = 100

function Format-SrtTime([double]$sec) {
  $ts = [TimeSpan]::FromSeconds([math]::Max(0, $sec))
  return "{0:D2}:{1:D2}:{2:D2},{3:D3}" -f $ts.Hours, $ts.Minutes, $ts.Seconds, $ts.Milliseconds
}

$srtLines = [System.Collections.ArrayList]::new()
$wavInputs = @()
$delayFilters = @()
$idx = 0

foreach ($seg in $timeline) {
  $idx++
  $wavPath = "$workDir\seg_$idx.wav"
  $synth.SetOutputToWaveFile($wavPath)
  $synth.Speak($seg.narration)
  $synth.SetOutputToNull()

  $delayMs = [int]([math]::Round([double]$seg.start * 1000))
  $wavInputs += "-i"
  $wavInputs += $wavPath
  $delayFilters += "[$($idx-1):a]aresample=44100,adelay=${delayMs}|${delayMs}[a$idx]"

  # SRT entry
  [void]$srtLines.Add("$idx")
  [void]$srtLines.Add("$(Format-SrtTime $seg.start) --> $(Format-SrtTime $seg.end)")
  [void]$srtLines.Add($seg.subtitle)
  [void]$srtLines.Add("")
}
$synth.Dispose()

$srtPath = "$docsDir\NexSales_Mobile_Demo.srt"
$srtLines | Set-Content -Path $srtPath -Encoding UTF8

# Mix all voiceover segments into one track matching totalDur
$voMixed = "$workDir\voiceover.wav"
$mixLabels = (1..$idx | ForEach-Object { "[a$_]" }) -join ""
$filterComplex = ($delayFilters -join "; ") + "; ${mixLabels}amix=inputs=${idx}:duration=longest:normalize=0,apad=whole_dur=${totalDur}[vo]"
$voArgs = @("-y") + $wavInputs + @("-filter_complex", $filterComplex, "-map", "[vo]", "-ar", "44100", "-ac", "2", $voMixed)
& $ffmpeg @voArgs

# 3. Generate gentle ambient background music track
$bgMusic = "$workDir\bg_music.wav"
# Warm C-maj7 -> F-maj7 chord pad with soft pulsing envelope
$expr = "0.25*(sin(2*PI*261.63*t)+sin(2*PI*329.63*t)+sin(2*PI*392.00*t)+sin(2*PI*493.88*t))*(0.6+0.4*sin(2*PI*0.25*t))"
& $ffmpeg -y -f lavfi -i "aevalsrc='${expr}':s=44100:d=${totalDur}" -af "lowpass=f=650,volume=0.10" -ac 2 $bgMusic

# 4. Burn subtitles + mix voiceover + background music into final MP4
$finalMp4 = "$docsDir\NexSales_Mobile_Demo.mp4"
$srtEscaped = ($srtPath -replace '\\','/' -replace ':','\:')
$subStyle = "FontName=Calibri,FontSize=15,Bold=1,PrimaryColour=&H00FFFFFF,OutlineColour=&H00000000,BackColour=&H990F172A,BorderStyle=4,Outline=1,Shadow=0,MarginV=26"

& $ffmpeg -y `
  -i $rawMerged `
  -i $voMixed `
  -i $bgMusic `
  -filter_complex "[0:v]subtitles='${srtEscaped}':force_style='${subStyle}'[vout];[1:a]volume=1.35[vo];[2:a]volume=0.22[bg];[vo][bg]amix=inputs=2:duration=first:normalize=0[aout]" `
  -map "[vout]" -map "[aout]" `
  -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p `
  -c:a aac -b:a 192k -movflags +faststart `
  $finalMp4

if ($LASTEXITCODE -ne 0) { throw "Final FFmpeg mux failed" }
Write-Host "FINAL VIDEO READY: $finalMp4"

# Clean up intermediate video clips & temp work directory
Remove-Item -Path "$docsDir\clip1.mp4","$docsDir\clip2.mp4","$docsDir\clip3.mp4","$docsDir\demo_timeline.json","$docsDir\NexSales_Mobile_Demo.srt" -Force -ErrorAction SilentlyContinue
Remove-Item -Path $workDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Cleaned up intermediate video files."
