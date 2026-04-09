function Get-OverlayStateAfterToggle {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Hidden', 'Visible')]
        [string]$CurrentState
    )

    if ($CurrentState -eq 'Hidden') {
        return 'Visible'
    }

    return 'Hidden'
}

function Get-BubblePosition {
    param(
        [Parameter(Mandatory)][double]$CursorX,
        [Parameter(Mandatory)][double]$CursorY,
        [Parameter(Mandatory)][double]$BubbleWidth,
        [Parameter(Mandatory)][double]$BubbleHeight,
        [double]$ScreenLeft = 0,
        [double]$ScreenTop = 0,
        [Parameter(Mandatory)][double]$ScreenWidth,
        [Parameter(Mandatory)][double]$ScreenHeight
    )

    $horizontalOffset = 12
    $verticalOffset = 10
    $screenRight = $ScreenLeft + $ScreenWidth
    $screenBottom = $ScreenTop + $ScreenHeight
    $left = $CursorX + $horizontalOffset
    $top = $CursorY + $verticalOffset

    if (($left + $BubbleWidth) -gt $screenRight) {
        $left = $CursorX - $BubbleWidth - $horizontalOffset
    }

    if (($top + $BubbleHeight) -gt $screenBottom) {
        $top = $CursorY - $BubbleHeight - $verticalOffset - 10
    }

    if ($left -lt $ScreenLeft) { $left = $ScreenLeft }
    if ($top -lt $ScreenTop) { $top = $ScreenTop }

    [pscustomobject]@{
        Left = [math]::Round($left)
        Top = [math]::Round($top)
    }
}

function Get-HighlightBounds {
    param(
        [Parameter(Mandatory)][double]$CursorX,
        [Parameter(Mandatory)][double]$CursorY,
        [Parameter(Mandatory)][double]$Diameter
    )

    $radius = $Diameter / 2

    [pscustomobject]@{
        Left = [math]::Round($CursorX - $radius)
        Top = [math]::Round($CursorY - $radius)
        Width = [math]::Round($Diameter)
        Height = [math]::Round($Diameter)
    }
}

function Get-OverlayMetrics {
    param(
        [Parameter(Mandatory)][double]$ScreenWidth,
        [Parameter(Mandatory)][double]$ScreenHeight
    )

    $baseWidth = 1920.0
    $baseHeight = 1080.0
    $scale = [math]::Min($ScreenWidth / $baseWidth, $ScreenHeight / $baseHeight)
    $scale = [math]::Max(0.82, [math]::Min(1.15, $scale))

    [pscustomobject]@{
        Scale = [math]::Round($scale, 2)
        GlowDiameter = [math]::Round(76 * $scale)
        HatWidth = [math]::Round(118 * $scale)
        HatHeight = [math]::Round(92 * $scale)
        CursorOffsetX = [math]::Round(54 * $scale)
        CursorOffsetY = [math]::Round(58 * $scale)
        GlowBlurRadius = [math]::Round(24 * $scale)
    }
}

Export-ModuleMember -Function Get-OverlayStateAfterToggle, Get-BubblePosition, Get-HighlightBounds, Get-OverlayMetrics
