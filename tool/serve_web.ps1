# Local static server for Flutter's compiled web build.
# It binds only to localhost and opens the test URL once the build is ready.
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\build\web')).Path
$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add('http://localhost:8080/')
$listener.Start()

Start-Process 'http://localhost:8080/'
Write-Host 'EduManage is running at http://localhost:8080/' -ForegroundColor Green
Write-Host 'Keep this window open while testing. Press Ctrl+C here to stop it.'

$contentTypes = @{
  '.css' = 'text/css; charset=utf-8'
  '.dart' = 'application/javascript; charset=utf-8'
  '.html' = 'text/html; charset=utf-8'
  '.ico' = 'image/x-icon'
  '.js' = 'application/javascript; charset=utf-8'
  '.json' = 'application/json; charset=utf-8'
  '.map' = 'application/json; charset=utf-8'
  '.png' = 'image/png'
  '.svg' = 'image/svg+xml'
  '.wasm' = 'application/wasm'
  '.woff' = 'font/woff'
  '.woff2' = 'font/woff2'
}

try {
  while ($listener.IsListening) {
    $context = $listener.GetContext()
    $relative = [Uri]::UnescapeDataString($context.Request.Url.AbsolutePath).TrimStart('/')
    if ([string]::IsNullOrWhiteSpace($relative)) { $relative = 'index.html' }
    $candidate = Join-Path $root $relative
    $file = [IO.Path]::GetFullPath($candidate)
    if (-not $file.StartsWith($root, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
      $file = Join-Path $root 'index.html'
    }
    $bytes = [IO.File]::ReadAllBytes($file)
    $extension = [IO.Path]::GetExtension($file).ToLowerInvariant()
    $context.Response.ContentType = $contentTypes[$extension]
    if ([string]::IsNullOrWhiteSpace($context.Response.ContentType)) {
      $context.Response.ContentType = 'application/octet-stream'
    }
    $context.Response.ContentLength64 = $bytes.Length
    $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $context.Response.Close()
  }
} finally {
  $listener.Close()
}
