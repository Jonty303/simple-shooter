# Compose the actual Blender inspection PNGs on Windows using the M03 review-sheet workflow.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$docs = Join-Path $PSScriptRoot '../../docs/m05a'
$assets = (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'presets/collection.json') | ConvertFrom-Json).assets
$tileWidth = 262
$tileHeight = 248
$columns = 6
$rows = [Math]::Ceiling($assets.Count / $columns)
$canvas = [Drawing.Bitmap]::new($columns*$tileWidth + 32, [int]($rows*$tileHeight + 90))
$g = [Drawing.Graphics]::FromImage($canvas)
$title = [Drawing.Font]::new('Segoe UI',19,[Drawing.FontStyle]::Bold)
$caption = [Drawing.Font]::new('Segoe UI',10,[Drawing.FontStyle]::Bold)
$code = [Drawing.Font]::new('Consolas',9)
$accent = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(202,185,124))
try {
    $g.Clear([Drawing.Color]::FromArgb(33,39,39))
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.DrawString('Industrial asset laboratory', $title, [Drawing.Brushes]::White, 18,8)
    $g.DrawString('SIMPLE SHOOTER   /   M05A     •     STUDIO INVENTORY', $code, $accent,20,47)
    for ($i=0; $i -lt $assets.Count; $i++) {
        $a=$assets[$i]
        $x=16+($i % $columns)*$tileWidth
        $y=77+[Math]::Floor($i/$columns)*$tileHeight
        $image=[Drawing.Image]::FromFile((Join-Path $docs ("views/"+$a.key+"/front.png")))
        try { $g.DrawImage($image,[Drawing.Rectangle]::new($x,$y,250,200)) }
        finally { $image.Dispose() }
        $g.DrawString($a.id,$code,$accent,$x,$y+202)
        $g.DrawString($a.name,$caption,[Drawing.Brushes]::White,$x,$y+216)
    }
    $canvas.Save((Join-Path $docs 'contact-sheet.png'),[Drawing.Imaging.ImageFormat]::Png)
} finally {
    $g.Dispose()
    $canvas.Dispose()
    $title.Dispose()
    $caption.Dispose()
    $code.Dispose()
    $accent.Dispose()
}
