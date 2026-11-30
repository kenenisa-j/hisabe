Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]

function Run-Ocr($path) {
    $fileTask = [Windows.Storage.StorageFile]::GetFileFromPathAsync($path)
    $file = $fileTask.GetAwaiter().GetResult()
    $streamTask = $file.OpenAsync([Windows.Storage.FileAccessMode]::Read)
    $stream = $streamTask.GetAwaiter().GetResult()
    $decoderTask = [Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)
    $decoder = $decoderTask.GetAwaiter().GetResult()
    $bitmapTask = $decoder.GetSoftwareBitmapAsync()
    $bitmap = $bitmapTask.GetAwaiter().GetResult()
    $engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
    $ocrTask = $engine.RecognizeAsync($bitmap)
    $ocrResult = $ocrTask.GetAwaiter().GetResult()
    return $ocrResult.Text
}

$images = @('media_1796032847289_c793d327.jpg', 'media_1796032890261_d2a7bead.jpg', 'media_1796033013983_ebf8f36d.jpg')
foreach ($img in $images) {
    $p = "C:\Users\User\.gemini\antigravity\brain\29c160ad-6e6b-4a9a-89d1-68d0636a50e8\.user_uploaded\$img"
    Write-Host "=== $img ==="
    try {
        $res = Run-Ocr $p
        Write-Host $res
    } catch {
        Write-Host "Error: $_"
    }
}
