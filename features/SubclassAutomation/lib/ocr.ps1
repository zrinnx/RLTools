# Reads the words in an image with Windows' built-in OCR (no downloads needed).
# Usage: powershell.exe -NoProfile -ExecutionPolicy Bypass -File ocr.ps1 <image> [scale]
# Prints one word per line:  text|x|y|w|h   (coordinates in the ORIGINAL image)
param([string]$Image, [double]$Scale = 3)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Runtime.WindowsRuntime

# upscale (small game text reads much better bigger)
$src = [System.Drawing.Bitmap]::FromFile($Image)
$w = [int]($src.Width * $Scale); $h = [int]($src.Height * $Scale)
$big = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($big)
$g.InterpolationMode = 'HighQualityBicubic'
$g.DrawImage($src, 0, 0, $w, $h); $g.Dispose(); $src.Dispose()
$tmp = [IO.Path]::Combine([IO.Path]::GetTempPath(), "potionmacro_ocr.png")
$big.Save($tmp, [System.Drawing.Imaging.ImageFormat]::Png); $big.Dispose()

$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await($op, [Type]$type) {
    $t = $asTask.MakeGenericMethod($type).Invoke($null, @($op)); $t.Wait(-1) | Out-Null; $t.Result
}
[void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
[void][Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
[void][Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]

$file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($tmp)) ([Windows.Storage.StorageFile])
$stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
$decoder = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
$bitmap = Await ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
$result = Await ($engine.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
foreach ($line in $result.Lines) {
    foreach ($word in $line.Words) {
        $r = $word.BoundingRect
        "{0}|{1}|{2}|{3}|{4}" -f $word.Text, [int]($r.X / $Scale), [int]($r.Y / $Scale), [int]($r.Width / $Scale), [int]($r.Height / $Scale)
    }
}
$stream.Dispose()
