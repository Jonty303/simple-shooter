# Compose review sheets from the rendered PNGs without changing their colour or crop.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$views = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../docs/m03b/views'))
function Write-Sheet($name, $title, $tiles, $columns, $width) {
    $height = [int]($width * 0.8)
    $rows = [int][Math]::Ceiling($tiles.Count / $columns)
    $bitmap = [Drawing.Bitmap]::new($width * $columns, 58 + $rows * ($height + 34))
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    $heading = [Drawing.Font]::new('Segoe UI', 18, [Drawing.FontStyle]::Bold)
    $caption = [Drawing.Font]::new('Segoe UI', 11)
    try {
        $graphics.Clear([Drawing.Color]::FromArgb(28,36,43))
        $graphics.InterpolationMode = 'HighQualityBicubic'
        $graphics.DrawString($title, $heading, [Drawing.Brushes]::White, 12, 10)
        for ($i = 0; $i -lt $tiles.Count; $i++) {
            $image = [Drawing.Image]::FromFile((Join-Path $views ($tiles[$i][0] + '.png')))
            $x = ($i % $columns) * $width
            $y = 58 + [Math]::Floor($i / $columns) * ($height + 34)
            try { $graphics.DrawImage($image, [Drawing.Rectangle]::new($x,$y,$width,$height)) }
            finally { $image.Dispose() }
            $graphics.DrawString($tiles[$i][1], $caption, [Drawing.Brushes]::White, $x+10, $y+$height+4)
        }
        $bitmap.Save((Join-Path $views ($name + '.png')), [Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $caption.Dispose()
        $heading.Dispose()
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}
$tiles = foreach ($stage in 'source','master') {
    foreach ($angle in 'front','top','side') { ,@("$stage-$angle", "$stage / $angle") }
}
Write-Sheet 'comparison' 'Player tank   /   Source and prepared master' $tiles 3 400
$tiles = foreach ($yaw in 0,45,90,135,180,225,270,315) {
    ,@(('master-yaw-{0:d3}' -f $yaw), "$yaw degrees")
}
Write-Sheet 'rotation' 'Turret rotation   /   Stationary hull' $tiles 4 300
