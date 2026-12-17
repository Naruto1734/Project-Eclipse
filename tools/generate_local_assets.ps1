$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)

$surfaceColors = @{
    concrete = @(92, 96, 102)
    wet_asphalt = @(46, 52, 62)
    metal_grate = @(108, 116, 124)
    wood_floor = @(110, 78, 52)
    dirt_rubble = @(104, 92, 78)
    water_puddle = @(48, 76, 104)
}

foreach ($tier in @(@('low', 256), @('medium', 512), @('high', 1024))) {
    $tierName = [string]$tier[0]
    $size = [int]$tier[1]
    foreach ($surface in $surfaceColors.Keys) {
        $rgb = $surfaceColors[$surface]
        $kinds = @('albedo')
        if ($tierName -ne 'low') { $kinds += 'normal' }
        if ($tierName -eq 'high') { $kinds += 'ao' }
        foreach ($kind in $kinds) {
            $base = if ($kind -eq 'albedo') { "rgb($($rgb[0]),$($rgb[1]),$($rgb[2]))" } elseif ($kind -eq 'normal') { 'rgb(128,128,255)' } else { 'rgb(190,190,190)' }
            $detail = if ($kind -eq 'albedo') { 'rgba(255,255,255,0.10)' } elseif ($kind -eq 'normal') { 'rgba(255,128,128,0.35)' } else { 'rgba(40,40,40,0.28)' }
            $lines = New-Object System.Collections.Generic.List[string]
            for ($i = 0; $i -lt 8; $i++) {
                if ($kind -eq 'ao') {
                    $cx = [int]($i * $size / 7)
                    $cy = [int]($i * $size / 5)
                    $r = [int]($size / 8)
                    $lines.Add("      <circle cx=`"$cx`" cy=`"$cy`" r=`"$r`" fill=`"$detail`" />")
                } elseif ($kind -eq 'normal') {
                    $x = [int]($i * $size / 9)
                    $w = [Math]::Max(2, [int]($size / 24))
                    $lines.Add("      <rect x=`"$x`" y=`"0`" width=`"$w`" height=`"$size`" fill=`"$detail`" />")
                } else {
                    $x = [int]($i * $size / 8)
                    $y = [int]($i * $size / 11)
                    $w = [int]($size / 3)
                    $h = [Math]::Max(2, [int]($size / 32))
                    $lines.Add("      <rect x=`"$x`" y=`"$y`" width=`"$w`" height=`"$h`" fill=`"$detail`" />")
                }
            }
            $rel = "assets/textures/$tierName/${surface}_${kind}.svg"
            $path = Join-Path $root ($rel -replace '/', [IO.Path]::DirectorySeparatorChar)
            $dir = Split-Path -Parent $path
            if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
            $svg = "<svg xmlns=`"http://www.w3.org/2000/svg`" width=`"$size`" height=`"$size`" viewBox=`"0 0 $size $size`">`n  <rect width=`"$size`" height=`"$size`" fill=`"$base`" />`n  <g>`n$($lines -join "`n")`n  </g>`n</svg>`n"
            [IO.File]::WriteAllText($path, $svg, $utf8)
        }
    }
}

function Write-Wave([string]$rel, [string]$cue, [double]$seconds, [int]$seedOffset = 0) {
    $path = Join-Path $root ($rel -replace '/', [IO.Path]::DirectorySeparatorChar)
    if (Test-Path $path) { return }
    $dir = Split-Path -Parent $path
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $rate = 22050
    $frames = [int]($seconds * $rate)
    $base = 90.0
    foreach ($ch in $cue.ToCharArray()) { $base += [int][char]$ch }
    $base = 90.0 + ($base % 240)
    $fs = [IO.File]::Open($path, [IO.FileMode]::Create)
    $writer = New-Object System.IO.BinaryWriter($fs)
    $dataBytes = $frames * 2
    $writer.Write([char[]]'RIFF')
    $writer.Write([int](36 + $dataBytes))
    $writer.Write([char[]]'WAVEfmt ')
    $writer.Write([int]16)
    $writer.Write([int16]1)
    $writer.Write([int16]1)
    $writer.Write([int]$rate)
    $writer.Write([int]($rate * 2))
    $writer.Write([int16]2)
    $writer.Write([int16]16)
    $writer.Write([char[]]'data')
    $writer.Write([int]$dataBytes)
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $hash = $md5.ComputeHash([Text.Encoding]::UTF8.GetBytes("$cue|$seedOffset"))
    for ($i = 0; $i -lt $frames; $i++) {
        $phase = 2 * [Math]::PI * $base * ($i / [double]$rate)
        $envelope = 0.65 + 0.35 * [Math]::Sin(2 * [Math]::PI * ($i / [double]$frames))
        $noise = (($hash[$i % $hash.Length] - 127.5) / 127.5) * 0.22
        $sample = [Math]::Max(-1.0, [Math]::Min(1.0, ([Math]::Sin($phase) * 0.55 + $noise) * $envelope))
        $writer.Write([int16]($sample * 32767))
    }
    $writer.Dispose()
}

foreach ($cue in @('amb_subway', 'amb_outskirts', 'amb_district', 'amb_arena')) {
    Write-Wave "assets/audio/ambience/$cue.wav" $cue 2.0
}
$variationCues = @(
    'gun_pistol_fire', 'gun_smg_fire', 'gun_shotgun_fire', 'gun_ar_fire', 'gun_sniper_fire',
    'reload_mag_release', 'reload_slide_rack', 'medkit_zip', 'drink_crack',
    'ashpup_growl', 'aberrant_growl', 'pet_happy_chirp', 'boss_form2_mutate', 'boss_form3_awaken',
    'voice_opening', 'voice_kaelen_wake'
)
foreach ($cue in $variationCues) {
    $family = 'movement'
    if ($cue.StartsWith('gun_') -or $cue.StartsWith('reload_')) { $family = 'combat' }
    elseif ($cue -in @('medkit_zip', 'drink_crack')) { $family = 'status' }
    elseif ($cue.StartsWith('ashpup') -or $cue.StartsWith('aberrant') -or $cue.StartsWith('pet_')) { $family = 'monsters' }
    elseif ($cue.StartsWith('boss_')) { $family = 'bosses' }
    elseif ($cue.StartsWith('voice_')) { $family = 'voice' }
    for ($i = 2; $i -le 6; $i++) {
        $suffix = $i.ToString('00')
        Write-Wave "assets/audio/$family/${cue}_${suffix}.wav" $cue 0.4 $i
    }
}
foreach ($cue in @('voice_opening', 'voice_malakor', 'voice_serum')) {
    Write-Wave "assets/audio/voice/$cue.wav" $cue 1.2
}

Write-Host 'Generated local source assets (banks skipped).'
