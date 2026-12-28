[CmdletBinding()]
param(
    [string]$OutDir = ""
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $OutDir = Join-Path $PSScriptRoot "..\assets"
}

if (-not (Test-Path -LiteralPath $OutDir)) {
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
}

function New-RoundedRectPath {
    param(
        [float]$X,
        [float]$Y,
        [float]$Width,
        [float]$Height,
        [float]$Radius
    )
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $Radius * 2.0
    $path.AddArc($X, $Y, $d, $d, 180, 90)
    $path.AddArc($X + $Width - $d, $Y, $d, $d, 270, 90)
    $path.AddArc($X + $Width - $d, $Y + $Height - $d, $d, $d, 0, 90)
    $path.AddArc($X, $Y + $Height - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Draw-CaMonogram {
    param(
        [System.Drawing.Graphics]$Graphics
    )

    $cPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $cBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 0xF0, 0xF3, 0xF6))
    $aPath = New-Object System.Drawing.Drawing2D.GraphicsPath([System.Drawing.Drawing2D.FillMode]::Alternate)
    $aBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 0x58, 0xA6, 0xFF))
    try {
        # Geometric "C" (x=148..436, y=272..752, uniform 96px stroke weight)
        $cPath.AddLine(436.0, 272.0, 292.0, 272.0)
        $cPath.AddArc(148.0, 272.0, 288.0, 288.0, 270.0, -90.0)
        $cPath.AddLine(148.0, 416.0, 148.0, 608.0)
        $cPath.AddArc(148.0, 464.0, 288.0, 288.0, 180.0, -90.0)
        $cPath.AddLine(292.0, 752.0, 436.0, 752.0)
        $cPath.AddLine(436.0, 752.0, 436.0, 656.0)
        $cPath.AddLine(436.0, 656.0, 292.0, 656.0)
        $cPath.AddArc(244.0, 560.0, 96.0, 96.0, 90.0, 90.0)
        $cPath.AddLine(244.0, 608.0, 244.0, 416.0)
        $cPath.AddArc(244.0, 368.0, 96.0, 96.0, 180.0, 90.0)
        $cPath.AddLine(292.0, 368.0, 436.0, 368.0)
        $cPath.CloseFigure()
        $Graphics.FillPath($cBrush, $cPath)

        # Geometric "A" (x=476..876, y=272..752, even-odd triangular counter hole)
        $aPath.AddPolygon(@(
            [System.Drawing.PointF]::new(628.0, 272.0),
            [System.Drawing.PointF]::new(724.0, 272.0),
            [System.Drawing.PointF]::new(876.0, 752.0),
            [System.Drawing.PointF]::new(772.0, 752.0),
            [System.Drawing.PointF]::new(740.0, 640.0),
            [System.Drawing.PointF]::new(612.0, 640.0),
            [System.Drawing.PointF]::new(580.0, 752.0),
            [System.Drawing.PointF]::new(476.0, 752.0)
        ))
        $aPath.CloseFigure()
        $aPath.StartFigure()
        $aPath.AddPolygon(@(
            [System.Drawing.PointF]::new(676.0, 400.0),
            [System.Drawing.PointF]::new(636.0, 552.0),
            [System.Drawing.PointF]::new(716.0, 552.0)
        ))
        $aPath.CloseFigure()
        $Graphics.FillPath($aBrush, $aPath)
    } finally {
        $aBrush.Dispose()
        $aPath.Dispose()
        $cBrush.Dispose()
        $cPath.Dispose()
    }
}

function New-LogoPng {
    param(
        [string]$FilePath,
        [bool]$Squircle
    )

    $size = 1024
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

        if ($Squircle) {
            $g.Clear([System.Drawing.Color]::Transparent)

            $pad = 24.0
            $sqSize = [float]($size - 2.0 * $pad) # 976
            $sqRadius = 215.0

            $outerPath = New-RoundedRectPath -X $pad -Y $pad -Width $sqSize -Height $sqSize -Radius $sqRadius
            $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
                [System.Drawing.PointF]::new($pad, $pad),
                [System.Drawing.PointF]::new($pad + $sqSize, $pad + $sqSize),
                [System.Drawing.Color]::FromArgb(255, 0x14, 0x17, 0x1C),
                [System.Drawing.Color]::FromArgb(255, 0x1C, 0x21, 0x28)
            )
            try {
                $g.FillPath($bgBrush, $outerPath)
            } finally {
                $bgBrush.Dispose()
            }

            # Neutral metallic inner rim (#4B5563 -> #2B313A)
            $rimInset = 10.0
            $rimPath = New-RoundedRectPath `
                -X ($pad + $rimInset) `
                -Y ($pad + $rimInset) `
                -Width ($sqSize - 2.0 * $rimInset) `
                -Height ($sqSize - 2.0 * $rimInset) `
                -Radius ($sqRadius - $rimInset)
            $rimBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
                [System.Drawing.PointF]::new($pad, $pad),
                [System.Drawing.PointF]::new($pad + $sqSize, $pad + $sqSize),
                [System.Drawing.Color]::FromArgb(255, 0x4B, 0x55, 0x63),
                [System.Drawing.Color]::FromArgb(255, 0x2B, 0x31, 0x3A)
            )
            $rimPen = New-Object System.Drawing.Pen($rimBrush, 14.0)
            try {
                $g.DrawPath($rimPen, $rimPath)
            } finally {
                $rimPen.Dispose()
                $rimBrush.Dispose()
                $rimPath.Dispose()
            }

            # Subtle dark outer crisp hairline
            $edgePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 0x0B, 0x0D, 0x10), 4.0)
            try {
                $g.DrawPath($edgePen, $outerPath)
            } finally {
                $edgePen.Dispose()
                $outerPath.Dispose()
            }
        } else {
            $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
                [System.Drawing.PointF]::new(0.0, 0.0),
                [System.Drawing.PointF]::new([float]$size, [float]$size),
                [System.Drawing.Color]::FromArgb(255, 0x14, 0x17, 0x1C),
                [System.Drawing.Color]::FromArgb(255, 0x1C, 0x21, 0x28)
            )
            try {
                $g.FillRectangle($bgBrush, 0.0, 0.0, [float]$size, [float]$size)
            } finally {
                $bgBrush.Dispose()
            }
        }

        Draw-CaMonogram -Graphics $g

        $resolvedOut = [System.IO.Path]::GetFullPath($FilePath)
        $bmp.Save($resolvedOut, [System.Drawing.Imaging.ImageFormat]::Png)
        Write-Output "Generated $resolvedOut (${size}x${size})"
    } finally {
        $g.Dispose()
        $bmp.Dispose()
    }
}

$resolvedOutDir = [System.IO.Path]::GetFullPath($OutDir)
New-LogoPng -FilePath (Join-Path $resolvedOutDir "caelapps-avatar.png") -Squircle $false
New-LogoPng -FilePath (Join-Path $resolvedOutDir "caelapps-icon.png") -Squircle $true
