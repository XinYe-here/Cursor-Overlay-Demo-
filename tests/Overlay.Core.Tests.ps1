Import-Module (Join-Path $PSScriptRoot '..\Overlay.Core.psm1') -Force

Describe 'Get-OverlayStateAfterToggle' {
    It 'switches hidden to visible' {
        Get-OverlayStateAfterToggle -CurrentState 'Hidden' | Should Be 'Visible'
    }

    It 'switches visible to hidden' {
        Get-OverlayStateAfterToggle -CurrentState 'Visible' | Should Be 'Hidden'
    }
}

Describe 'Get-BubblePosition' {
    It 'places the bubble to the right and below when there is room' {
        $result = Get-BubblePosition `
            -CursorX 400 -CursorY 300 `
            -BubbleWidth 260 -BubbleHeight 110 `
            -ScreenWidth 1280 -ScreenHeight 720

        $result.Left | Should Be 412
        $result.Top | Should Be 310
    }

    It 'moves the bubble to the left when the right edge would overflow' {
        $result = Get-BubblePosition `
            -CursorX 1180 -CursorY 300 `
            -BubbleWidth 260 -BubbleHeight 110 `
            -ScreenWidth 1280 -ScreenHeight 720

        $result.Left | Should Be 908
        $result.Top | Should Be 310
    }

    It 'moves the bubble upward when the bottom edge would overflow' {
        $result = Get-BubblePosition `
            -CursorX 400 -CursorY 690 `
            -BubbleWidth 260 -BubbleHeight 110 `
            -ScreenWidth 1280 -ScreenHeight 720

        $result.Left | Should Be 412
        $result.Top | Should Be 560
    }

    It 'respects a negative screen origin when clamping the bubble' {
        $result = Get-BubblePosition `
            -CursorX -100 -CursorY 300 `
            -BubbleWidth 2000 -BubbleHeight 110 `
            -ScreenLeft -1920 -ScreenTop 0 `
            -ScreenWidth 1920 -ScreenHeight 720

        $result.Left | Should Be -1920
        $result.Top | Should Be 310
    }
}

Describe 'Get-HighlightBounds' {
    It 'centers the highlight around the cursor' {
        $result = Get-HighlightBounds -CursorX 250 -CursorY 180 -Diameter 72

        $result.Left | Should Be 214
        $result.Top | Should Be 144
        $result.Width | Should Be 72
        $result.Height | Should Be 72
    }

    It 'handles negative cursor coordinates' {
        $result = Get-HighlightBounds -CursorX -10 -CursorY -20 -Diameter 40

        $result.Left | Should Be -30
        $result.Top | Should Be -40
        $result.Width | Should Be 40
        $result.Height | Should Be 40
    }
}

Describe 'Get-OverlayMetrics' {
    It 'returns the base overlay metrics for a 1080p screen' {
        $result = Get-OverlayMetrics -ScreenWidth 1920 -ScreenHeight 1080

        $result.Scale | Should Be 1
        $result.GlowDiameter | Should Be 76
        $result.HatWidth | Should Be 118
        $result.HatHeight | Should Be 92
        $result.CursorOffsetX | Should Be 54
        $result.CursorOffsetY | Should Be 58
        $result.GlowBlurRadius | Should Be 24
    }

    It 'shrinks metrics for smaller screens with a lower bound' {
        $result = Get-OverlayMetrics -ScreenWidth 1280 -ScreenHeight 720

        $result.Scale | Should Be 0.82
        $result.GlowDiameter | Should Be 62
        $result.HatWidth | Should Be 97
        $result.HatHeight | Should Be 75
        $result.CursorOffsetX | Should Be 44
        $result.CursorOffsetY | Should Be 48
        $result.GlowBlurRadius | Should Be 20
    }

    It 'caps metrics for very large screens with an upper bound' {
        $result = Get-OverlayMetrics -ScreenWidth 3840 -ScreenHeight 2160

        $result.Scale | Should Be 1.15
        $result.GlowDiameter | Should Be 87
        $result.HatWidth | Should Be 136
        $result.HatHeight | Should Be 106
        $result.CursorOffsetX | Should Be 62
        $result.CursorOffsetY | Should Be 67
        $result.GlowBlurRadius | Should Be 28
    }
}
