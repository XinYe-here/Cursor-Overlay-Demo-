& (Join-Path $PSScriptRoot 'run_demo_adaptive.ps1')
return

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not ('ClickorDpi' -as [type])) {
    $dpiSource = @'
using System;
using System.Runtime.InteropServices;

public static class ClickorDpi
{
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SetProcessDPIAware();

    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SetProcessDpiAwarenessContext(IntPtr dpiContext);

    [DllImport("shcore.dll", SetLastError = true)]
    public static extern int SetProcessDpiAwareness(int awareness);
}
'@

    Add-Type -TypeDefinition $dpiSource
}

try {
    [void][ClickorDpi]::SetProcessDpiAwarenessContext([IntPtr](-4))
}
catch {
    try {
        [void][ClickorDpi]::SetProcessDpiAwareness(2)
    }
    catch {
        try {
            [void][ClickorDpi]::SetProcessDPIAware()
        }
        catch {
        }
    }
}

Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

Import-Module (Join-Path $PSScriptRoot 'Overlay.Core.psm1') -Force

if (-not ('ClickorNative' -as [type])) {
    $source = @'
using System;
using System.Runtime.InteropServices;

public static class ClickorNative
{
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT
    {
        public int X;
        public int Y;
    }

    [DllImport("user32.dll")]
    public static extern bool GetCursorPos(out POINT lpPoint);

    [DllImport("user32.dll")]
    public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);

    [DllImport("user32.dll")]
    public static extern bool UnregisterHotKey(IntPtr hWnd, int id);

    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtr", SetLastError = true)]
    private static extern IntPtr GetWindowLongPtr64(IntPtr hWnd, int nIndex);

    [DllImport("user32.dll", EntryPoint = "GetWindowLong", SetLastError = true)]
    private static extern IntPtr GetWindowLongPtr32(IntPtr hWnd, int nIndex);

    [DllImport("user32.dll", EntryPoint = "SetWindowLongPtr", SetLastError = true)]
    private static extern IntPtr SetWindowLongPtr64(IntPtr hWnd, int nIndex, IntPtr dwNewLong);

    [DllImport("user32.dll", EntryPoint = "SetWindowLong", SetLastError = true)]
    private static extern IntPtr SetWindowLongPtr32(IntPtr hWnd, int nIndex, IntPtr dwNewLong);

    public static IntPtr GetWindowLongPtr(IntPtr hWnd, int nIndex)
    {
        return IntPtr.Size == 8 ? GetWindowLongPtr64(hWnd, nIndex) : GetWindowLongPtr32(hWnd, nIndex);
    }

    public static IntPtr SetWindowLongPtr(IntPtr hWnd, int nIndex, IntPtr dwNewLong)
    {
        return IntPtr.Size == 8 ? SetWindowLongPtr64(hWnd, nIndex, dwNewLong) : SetWindowLongPtr32(hWnd, nIndex, dwNewLong);
    }
}
'@

    Add-Type -TypeDefinition $source
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        WindowStyle="None"
        ResizeMode="NoResize"
        AllowsTransparency="True"
        Background="Transparent"
        ShowInTaskbar="False"
        ShowActivated="False"
        Focusable="False"
        Topmost="True"
        WindowStartupLocation="Manual"
        SizeToContent="Manual"
        Left="0"
        Top="0"
        Width="100"
        Height="100"
        Opacity="0"
        IsHitTestVisible="False">
    <Canvas Name="RootCanvas" IsHitTestVisible="False">
        <Ellipse Name="HighlightGlow"
                 Width="76"
                 Height="76"
                 Fill="#50F8D75B"
                 Visibility="Collapsed" />
        <Viewbox Name="HatCharm"
                 Width="118"
                 Height="92"
                 Visibility="Collapsed"
                 RenderTransformOrigin="0.5,0.58">
            <Canvas Width="150" Height="118">
                <Path Fill="#1F61D4"
                      Stroke="#101521"
                      StrokeThickness="4.5"
                      Data="M39,48 C57,20 89,8 116,14 C136,19 141,35 133,45 C124,56 108,61 89,60 L47,58 C38,58 33,52 39,48 Z" />
                <Path Fill="#FFD25A"
                      Stroke="#101521"
                      StrokeThickness="4.5"
                      Data="M46,37 C62,30 83,29 101,31 C114,32 124,34 129,38 C122,43 112,46 99,46 L56,45 C50,45 46,42 46,37 Z" />
                <Path Fill="#1B56C0"
                      Stroke="#101521"
                      StrokeThickness="4.5"
                      Data="M18,68 C28,56 49,51 74,50 L105,51 C126,52 140,57 143,66 C143,74 134,80 121,83 L36,84 C23,82 13,76 13,69 C13,69 15,68 18,68 Z" />
                <Path Fill="#FFD25A"
                      Stroke="#101521"
                      StrokeThickness="4.5"
                      Data="M31,67 C42,61 57,59 77,59 L108,60 C119,61 128,63 132,67 C127,71 118,74 107,75 L44,76 C36,76 31,73 31,67 Z" />
                <Polygon Fill="#FFD95A"
                         Stroke="#101521"
                         StrokeThickness="4"
                         Points="129,44 134,53 145,55 137,63 139,73 129,67 119,73 121,63 113,55 124,53" />
            </Canvas>
        </Viewbox>
        <Border Name="BubbleCard"
                Width="260"
                Height="110"
                CornerRadius="22"
                Background="#F9FFFFFF"
                BorderBrush="#15000000"
                BorderThickness="1"
                Visibility="Collapsed">
            <StackPanel Margin="18,14,18,14">
                <TextBlock Text="Clickor WPF Demo"
                           FontSize="18"
                           FontWeight="Bold"
                           Foreground="#4D82F3" />
                <TextBlock Name="ToggleHintText"
                           Margin="0,10,0,0"
                           Text=""
                           FontSize="13"
                           Foreground="#334155" />
                <TextBlock Name="ExitHintText"
                           Margin="0,4,0,0"
                           Text=""
                           FontSize="13"
                           Foreground="#334155" />
            </StackPanel>
        </Border>
    </Canvas>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
$rootCanvas = [System.Windows.Controls.Canvas]$window.FindName('RootCanvas')
$highlightGlow = [System.Windows.Shapes.Ellipse]$window.FindName('HighlightGlow')
$hatCharm = [System.Windows.FrameworkElement]$window.FindName('HatCharm')
$bubbleCard = [System.Windows.Controls.Border]$window.FindName('BubbleCard')
$toggleHintText = [System.Windows.Controls.TextBlock]$window.FindName('ToggleHintText')
$exitHintText = [System.Windows.Controls.TextBlock]$window.FindName('ExitHintText')

$toggleHintText.Text = 'Ctrl+Alt+Space ' + [string][char]0x663E + [string][char]0x793A + '/' + [string][char]0x9690 + [string][char]0x85CF
$exitHintText.Text = 'Ctrl+Alt+Esc ' + [string][char]0x9000 + [string][char]0x51FA
$bubbleCard.Effect = New-Object System.Windows.Media.Effects.DropShadowEffect -Property @{
    BlurRadius = 28
    ShadowDepth = 8
    Direction = 315
    Color = [System.Windows.Media.Color]::FromArgb(0x55, 0x00, 0x00, 0x00)
    Opacity = 0.35
    RenderingBias = [System.Windows.Media.Effects.RenderingBias]::Quality
}

$script:state = 'Hidden'
$hotkeyToggleId = 9001
$hotkeyExitId = 9002
$modifier = 0x0001 -bor 0x0002
$wmHotKey = 0x0312
$gwlExStyle = -20
$wsExTransparent = 0x20
$wsExToolWindow = 0x80
$wsExNoActivate = 0x08000000

$script:virtualLeft = [System.Windows.SystemParameters]::VirtualScreenLeft
$script:virtualTop = [System.Windows.SystemParameters]::VirtualScreenTop
$script:virtualWidth = [System.Windows.SystemParameters]::VirtualScreenWidth
$script:virtualHeight = [System.Windows.SystemParameters]::VirtualScreenHeight
$script:windowHandle = [IntPtr]::Zero
$script:hwndSource = $null
$script:messageHook = $null
$script:hotkeysRegistered = $false
$script:cleanupComplete = $false
$script:startupException = $null
$script:visibilityTransitionId = 0
$script:fadeDuration = [TimeSpan]::FromMilliseconds(160)
$script:cursorAnchorOffsetX = 54
$script:cursorAnchorOffsetY = 58
$script:hatCardAnchorXRatio = 0.64
$script:hatCardAnchorYRatio = 0.50

$window.Left = $script:virtualLeft
$window.Top = $script:virtualTop
$window.Width = $script:virtualWidth
$window.Height = $script:virtualHeight
$rootCanvas.Width = $script:virtualWidth
$rootCanvas.Height = $script:virtualHeight

$highlightGlow.Effect = New-Object System.Windows.Media.Effects.BlurEffect -Property @{
    Radius = 24
}
$hatScale = New-Object System.Windows.Media.ScaleTransform
$hatScale.ScaleX = 1.0
$hatScale.ScaleY = 1.0
$hatCharm.RenderTransform = $hatScale

$breathEase = New-Object System.Windows.Media.Animation.SineEase
$breathEase.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseInOut

$hatScaleXAnimation = New-Object System.Windows.Media.Animation.DoubleAnimation
$hatScaleXAnimation.From = 0.97
$hatScaleXAnimation.To = 1.04
$hatScaleXAnimation.Duration = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(1800))
$hatScaleXAnimation.AutoReverse = $true
$hatScaleXAnimation.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
$hatScaleXAnimation.EasingFunction = $breathEase

$hatScaleYAnimation = New-Object System.Windows.Media.Animation.DoubleAnimation
$hatScaleYAnimation.From = 0.97
$hatScaleYAnimation.To = 1.04
$hatScaleYAnimation.Duration = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(1800))
$hatScaleYAnimation.AutoReverse = $true
$hatScaleYAnimation.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
$hatScaleYAnimation.EasingFunction = $breathEase

$glowOpacityAnimation = New-Object System.Windows.Media.Animation.DoubleAnimation
$glowOpacityAnimation.From = 0.26
$glowOpacityAnimation.To = 0.44
$glowOpacityAnimation.Duration = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(1800))
$glowOpacityAnimation.AutoReverse = $true
$glowOpacityAnimation.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
$glowOpacityAnimation.EasingFunction = $breathEase

$hatScale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty, $hatScaleXAnimation)
$hatScale.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $hatScaleYAnimation)
$highlightGlow.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $glowOpacityAnimation)

function Set-OverlayWindowStyles {
    param([Parameter(Mandatory)][IntPtr]$Handle)

    $existingStyle = [ClickorNative]::GetWindowLongPtr($Handle, $gwlExStyle)
    $updatedStyleValue = $existingStyle.ToInt64() -bor $wsExTransparent -bor $wsExToolWindow -bor $wsExNoActivate
    [void][ClickorNative]::SetWindowLongPtr($Handle, $gwlExStyle, [IntPtr]$updatedStyleValue)
}

function Set-OverlayVisibility {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Hidden', 'Visible')]
        [string]$NextState,
        [switch]$SkipAnimation
    )

    $script:state = $NextState
    $isVisible = $NextState -eq 'Visible'
    $targetOpacity = if ($isVisible) { 1.0 } else { 0.0 }
    $script:visibilityTransitionId++
    $transitionId = $script:visibilityTransitionId
    $currentOpacity = [double]$window.Opacity
    $window.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
    $window.Opacity = $currentOpacity

    if ($SkipAnimation) {
        $highlightGlow.Visibility = if ($isVisible) { 'Visible' } else { 'Collapsed' }
        $hatCharm.Visibility = if ($isVisible) { 'Visible' } else { 'Collapsed' }
        $bubbleCard.Visibility = 'Collapsed'
        $window.Opacity = $targetOpacity
        return
    }

    if ($isVisible) {
        $highlightGlow.Visibility = 'Visible'
        $hatCharm.Visibility = 'Visible'
        $bubbleCard.Visibility = 'Collapsed'
    }

    $fade = New-Object System.Windows.Media.Animation.DoubleAnimation
    $fade.Duration = [System.Windows.Duration]::new($script:fadeDuration)
    $fade.FillBehavior = [System.Windows.Media.Animation.FillBehavior]::Stop
    $fade.From = $currentOpacity
    $fade.To = $targetOpacity

    $window.Opacity = $targetOpacity

    if (-not $isVisible) {
        $fade.add_Completed({
            if ($script:state -eq 'Hidden' -and $script:visibilityTransitionId -eq $transitionId) {
                $highlightGlow.Visibility = 'Collapsed'
                $hatCharm.Visibility = 'Collapsed'
                $window.Opacity = 0
            }
        })
    }

    $window.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
}

function Update-OverlayPosition {
    $point = New-Object ClickorNative+POINT
    if (-not [ClickorNative]::GetCursorPos([ref]$point)) {
        return
    }

    $windowPoint = $window.PointFromScreen([System.Windows.Point]::new([double]$point.X, [double]$point.Y))
    $cursorX = [double]$windowPoint.X
    $cursorY = [double]$windowPoint.Y
    $anchorX = $cursorX + $script:cursorAnchorOffsetX
    $anchorY = $cursorY + $script:cursorAnchorOffsetY
    $hatLeft = [math]::Round($anchorX - ($hatCharm.Width / 2))
    $hatTop = [math]::Round($anchorY - ($hatCharm.Height / 2))

    $highlight = Get-HighlightBounds -CursorX $anchorX -CursorY $anchorY -Diameter $highlightGlow.Width

    [System.Windows.Controls.Canvas]::SetLeft($highlightGlow, $highlight.Left)
    [System.Windows.Controls.Canvas]::SetTop($highlightGlow, $highlight.Top)
    [System.Windows.Controls.Canvas]::SetLeft($hatCharm, $hatLeft)
    [System.Windows.Controls.Canvas]::SetTop($hatCharm, $hatTop)
}

function Cleanup-Demo {
    if ($script:cleanupComplete) {
        return
    }

    $script:cleanupComplete = $true
    $timer.Stop()

    if ($script:hotkeysRegistered -and $script:windowHandle -ne [IntPtr]::Zero) {
        [void][ClickorNative]::UnregisterHotKey($script:windowHandle, $hotkeyToggleId)
        [void][ClickorNative]::UnregisterHotKey($script:windowHandle, $hotkeyExitId)
    }

    if ($null -ne $script:hwndSource -and $null -ne $script:messageHook) {
        $script:hwndSource.RemoveHook($script:messageHook)
    }
}

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(25)
$timer.add_Tick({
    if ($script:state -eq 'Visible') {
        Update-OverlayPosition
    }
})

$script:messageHook = [System.Windows.Interop.HwndSourceHook]{
    param($hwnd, $msg, $wParam, $lParam, [ref]$handled)

    if ($msg -eq $wmHotKey) {
        switch ($wParam.ToInt32()) {
            9001 {
                $nextState = Get-OverlayStateAfterToggle -CurrentState $script:state
                if ($nextState -eq 'Visible') {
                    Update-OverlayPosition
                    Set-OverlayVisibility -NextState $nextState
                    $timer.Start()
                }
                else {
                    $timer.Stop()
                    Set-OverlayVisibility -NextState $nextState
                }

                $handled.Value = $true
            }
            9002 {
                $handled.Value = $true
                $window.Close()
            }
        }
    }

    return [IntPtr]::Zero
}

$window.add_SourceInitialized({
    try {
        $interop = New-Object System.Windows.Interop.WindowInteropHelper $window
        $script:windowHandle = $interop.Handle
        Set-OverlayWindowStyles -Handle $script:windowHandle

        $script:hwndSource = [System.Windows.Interop.HwndSource]::FromHwnd($script:windowHandle)
        if ($null -eq $script:hwndSource) {
            throw 'Failed to initialize the WPF window source.'
        }

        $script:hwndSource.AddHook($script:messageHook)

        if (-not [ClickorNative]::RegisterHotKey($script:windowHandle, $hotkeyToggleId, $modifier, 0x20)) {
            throw 'Failed to register Ctrl+Alt+Space.'
        }

        if (-not [ClickorNative]::RegisterHotKey($script:windowHandle, $hotkeyExitId, $modifier, 0x1B)) {
            [void][ClickorNative]::UnregisterHotKey($script:windowHandle, $hotkeyToggleId)
            throw 'Failed to register Ctrl+Alt+Esc.'
        }

        $script:hotkeysRegistered = $true
        Set-OverlayVisibility -NextState 'Hidden' -SkipAnimation
    }
    catch {
        $script:startupException = $_.Exception
        $window.Close()
    }
})

$window.add_Closing({
    Cleanup-Demo
})

$window.add_Closed({
    $window.Dispatcher.BeginInvokeShutdown([System.Windows.Threading.DispatcherPriority]::Background)
})

Set-OverlayVisibility -NextState 'Hidden' -SkipAnimation
$window.Show()
[void][System.Windows.Threading.Dispatcher]::Run()

if ($null -ne $script:startupException) {
    throw $script:startupException
}
