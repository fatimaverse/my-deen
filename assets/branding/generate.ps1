# Run with Windows PowerShell (powershell.exe) from any directory.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationCore, WindowsBase

$project = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$res = Join-Path $project 'android/app/src/main/res'
[xml]$source = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'my_deen_mark.svg') -Raw
$paths = @($source.svg.path)
$tileColor = $source.svg.GetAttribute('data-tile')
$utf8 = [Text.UTF8Encoding]::new($false)

function New-Brush([string]$hex) {
    [Windows.Media.SolidColorBrush]::new([Windows.Media.ColorConverter]::ConvertFromString($hex))
}

$artwork = foreach ($path in $paths) {
    $geometry = [Windows.Media.Geometry]::Parse($path.GetAttribute('d'))
    # Android reserves a centered 66 dp circle in the 108 dp adaptive layer.
    foreach ($figure in $geometry.GetFlattenedPathGeometry().Figures) {
        $points = @($figure.StartPoint)
        foreach ($segment in $figure.Segments) { $points += @($segment.Points) }
        foreach ($point in $points) {
            if ([Math]::Pow($point.X - 54, 2) + [Math]::Pow($point.Y - 54, 2) -gt 33 * 33) {
                throw "$($path.id) exceeds the adaptive icon safe circle."
            }
        }
    }
    [PSCustomObject]@{ Geometry = $geometry; Brush = New-Brush $path.fill }
}

function Render-Icon([int]$size, [switch]$Store) {
    $visual = [Windows.Media.DrawingVisual]::new()
    $drawing = $visual.RenderOpen()
    $scale = $size / 108.0
    $drawing.PushTransform([Windows.Media.ScaleTransform]::new($scale, $scale))
    $tile = New-Brush $tileColor
    if ($Store) {
        $drawing.DrawRectangle($tile, $null, [Windows.Rect]::new(0, 0, 108, 108))
    } else {
        $drawing.DrawRoundedRectangle($tile, $null, [Windows.Rect]::new(3, 3, 102, 102), 22, 22)
    }
    foreach ($piece in $artwork) {
        $drawing.DrawGeometry($piece.Brush, $null, $piece.Geometry)
    }
    $drawing.Pop()
    $drawing.Close()
    $bitmap = [Windows.Media.Imaging.RenderTargetBitmap]::new(
        $size, $size, 96, 96, [Windows.Media.PixelFormats]::Pbgra32
    )
    $bitmap.Render($visual)
    return $bitmap
}

function Write-Png($bitmap, [IO.Stream]$stream) {
    $encoder = [Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $encoder.Save($stream)
}

function Save-Png($bitmap, [string]$file) {
    $stream = [IO.File]::Create($file)
    try { Write-Png $bitmap $stream } finally { $stream.Dispose() }
}

function Save-Vector([string]$name, [int]$size, [string[]]$fills) {
    $elements = for ($i = 0; $i -lt $paths.Count; $i++) {
        '    <path android:fillColor="{0}" android:pathData="{1}" />' -f $fills[$i], $paths[$i].d
    }
    $xml = @"
<?xml version="1.0" encoding="utf-8"?>
<!-- Generated from assets/branding/my_deen_mark.svg. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="$($size)dp"
    android:height="$($size)dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
$($elements -join [Environment]::NewLine)
</vector>
"@
    [IO.File]::WriteAllText((Join-Path $res "drawable/$name.xml"), $xml + [Environment]::NewLine, $utf8)
}

function New-IcoFrame([int]$size) {
    $bitmap = Render-Icon $size
    $stream = [IO.MemoryStream]::new()
    try {
        if ($size -eq 256) {
            Write-Png $bitmap $stream
        } else {
            # Smaller frames use standard 32-bit DIBs for Win32 icon consumers.
            $converted = [Windows.Media.Imaging.FormatConvertedBitmap]::new(
                $bitmap, [Windows.Media.PixelFormats]::Bgra32, $null, 0
            )
            $stride = $size * 4
            $pixels = [byte[]]::new($stride * $size)
            $converted.CopyPixels($pixels, $stride, 0)
            $maskStride = [int][Math]::Ceiling($size / 32.0) * 4
            $writer = [IO.BinaryWriter]::new($stream, $utf8, $true)
            try {
                $writer.Write([uint32]40)
                $writer.Write([int]$size)
                $writer.Write([int]($size * 2))
                $writer.Write([uint16]1)
                $writer.Write([uint16]32)
                foreach ($field in 1..6) { $writer.Write([uint32]0) }
                for ($y = $size - 1; $y -ge 0; $y--) {
                    $writer.Write($pixels, $y * $stride, $stride)
                }
                for ($y = $size - 1; $y -ge 0; $y--) {
                    $mask = [byte[]]::new($maskStride)
                    for ($x = 0; $x -lt $size; $x++) {
                        if ($pixels[$y * $stride + $x * 4 + 3] -eq 0) {
                            $column = [int][Math]::Floor($x / 8)
                            $mask[$column] = $mask[$column] -bor (128 -shr ($x % 8))
                        }
                    }
                    $writer.Write($mask)
                }
            } finally { $writer.Dispose() }
        }
        [PSCustomObject]@{ Size = $size; Bytes = $stream.ToArray() }
    } finally { $stream.Dispose() }
}

$densities = [ordered]@{ mdpi = 48; hdpi = 72; xhdpi = 96; xxhdpi = 144; xxxhdpi = 192 }
foreach ($density in $densities.Keys) {
    Save-Png (Render-Icon $densities[$density]) (Join-Path $res "mipmap-$density/ic_launcher.png")
}
Save-Png (Render-Icon 512 -Store) (Join-Path $PSScriptRoot 'my_deen_play_store.png')

$brandingFile = Join-Path $res 'values/branding.xml'
[xml]$branding = Get-Content -LiteralPath $brandingFile -Raw
$background = $branding.SelectSingleNode('/resources/color[@name="my_deen_icon_background"]')
if ($background.InnerText -ne $tileColor) {
    $background.InnerText = $tileColor
    $branding.Save($brandingFile)
}

Save-Vector 'my_deen_icon_foreground' 108 @($paths | ForEach-Object { $_.fill })
Save-Vector 'my_deen_icon_monochrome' 108 @('#FFFFFF', '#FFFFFF')
Save-Vector 'my_deen_splash_mark' 288 @('@color/my_deen_splash_mark', '@color/my_deen_splash_star')

$frames = @(16, 20, 24, 32, 40, 48, 64, 96, 128, 256 | ForEach-Object { New-IcoFrame $_ })
$ico = [IO.BinaryWriter]::new([IO.File]::Create((Join-Path $project 'windows/runner/resources/app_icon.ico')))
try {
    $ico.Write([uint16]0)
    $ico.Write([uint16]1)
    $ico.Write([uint16]$frames.Count)
    $offset = 6 + 16 * $frames.Count
    foreach ($frame in $frames) {
        $ico.Write([byte]($frame.Size % 256))
        $ico.Write([byte]($frame.Size % 256))
        $ico.Write([byte]0)
        $ico.Write([byte]0)
        $ico.Write([uint16]1)
        $ico.Write([uint16]32)
        $ico.Write([uint32]$frame.Bytes.Length)
        $ico.Write([uint32]$offset)
        $offset += $frame.Bytes.Length
    }
    foreach ($frame in $frames) { $ico.Write($frame.Bytes) }
} finally { $ico.Dispose() }
