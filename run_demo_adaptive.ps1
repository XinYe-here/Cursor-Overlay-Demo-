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

[xml]$overlayXaml = @"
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
    </Canvas>
</Window>
"@

$hotkeyToggleId = 9001
$hotkeyExitId = 9002
$modAlt = 0x0001
$modCtrl = 0x0002
$modNoRepeat = 0x4000
$modifier = $modAlt -bor $modCtrl -bor $modNoRepeat
$wmHotKey = 0x0312
$gwlExStyle = -20
$wsExTransparent = 0x20
$wsExToolWindow = 0x80
$wsExNoActivate = 0x08000000

$script:state = 'Hidden'
$script:contexts = @()
$script:visibleContext = $null
$script:hotkeyHost = $null
$script:windowHandle = [IntPtr]::Zero
$script:hwndSource = $null
$script:messageHook = $null
$script:hotkeysRegistered = $false
$script:cleanupComplete = $false
$script:startupException = $null
$script:fadeDuration = [TimeSpan]::FromMilliseconds(160)
$script:lastToggleAt = [datetime]::MinValue
$script:toggleDebounce = [TimeSpan]::FromMilliseconds(350)
$script:startupLogPath = Join-Path $PSScriptRoot 'adaptive-startup.log'

Set-Content -Path $script:startupLogPath -Value '' -Encoding UTF8

function Write-StartupLog {
    param([Parameter(Mandatory)][string]$Message)

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
    Add-Content -Path $script:startupLogPath -Value "$timestamp $Message" -Encoding UTF8
}

function Set-OverlayWindowStyles {
    param([Parameter(Mandatory)][IntPtr]$Handle)

    $existingStyle = [ClickorNative]::GetWindowLongPtr($Handle, $gwlExStyle)
    $updatedStyleValue = $existingStyle.ToInt64() -bor $wsExTransparent -bor $wsExToolWindow -bor $wsExNoActivate
    [void][ClickorNative]::SetWindowLongPtr($Handle, $gwlExStyle, [IntPtr]$updatedStyleValue)
}

function New-OverlayContext {
    param(
        [Parameter(Mandatory)][System.Windows.Forms.Screen]$Screen,
        [switch]$IsHotkeyHost
    )

    $reader = New-Object System.Xml.XmlNodeReader $overlayXaml
    $window = [Windows.Markup.XamlReader]::Load($reader)
    $rootCanvas = [System.Windows.Controls.Canvas]$window.FindName('RootCanvas')
    $highlightGlow = [System.Windows.Shapes.Ellipse]$window.FindName('HighlightGlow')
    $hatCharm = [System.Windows.FrameworkElement]$window.FindName('HatCharm')
    $metrics = Get-OverlayMetrics -ScreenWidth $Screen.Bounds.Width -ScreenHeight $Screen.Bounds.Height
    $customCharmPath = Join-Path $PSScriptRoot 'assets\charm.png'

    $window.Left = $Screen.Bounds.Left
    $window.Top = $Screen.Bounds.Top
    $window.Width = $Screen.Bounds.Width
    $window.Height = $Screen.Bounds.Height
    $rootCanvas.Width = $Screen.Bounds.Width
    $rootCanvas.Height = $Screen.Bounds.Height

    $highlightGlow.Width = $metrics.GlowDiameter
    $highlightGlow.Height = $metrics.GlowDiameter
    $highlightGlow.Effect = New-Object System.Windows.Media.Effects.BlurEffect -Property @{
        Radius = $metrics.GlowBlurRadius
    }

    $hatCharm.Width = $metrics.HatWidth
    $hatCharm.Height = $metrics.HatHeight

    if (Test-Path -LiteralPath $customCharmPath) {
        $bitmap = New-Object System.Windows.Media.Imaging.BitmapImage
        $bitmap.BeginInit()
        $bitmap.UriSource = [Uri]$customCharmPath
        $bitmap.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
        $bitmap.EndInit()
        $bitmap.Freeze()

        $imageCharm = New-Object System.Windows.Controls.Image
        $imageCharm.Source = $bitmap
        $imageCharm.Width = $metrics.HatWidth
        $imageCharm.Height = $metrics.HatHeight
        $imageCharm.Visibility = 'Collapsed'
        $imageCharm.Stretch = [System.Windows.Media.Stretch]::Uniform
        $imageCharm.RenderTransformOrigin = [System.Windows.Point]::new(0.5, 0.58)

        [void]$rootCanvas.Children.Remove($hatCharm)
        [void]$rootCanvas.Children.Add($imageCharm)
        $hatCharm = $imageCharm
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

    [pscustomobject]@{
        Screen = $Screen
        Bounds = $Screen.Bounds
        Window = $window
        RootCanvas = $rootCanvas
        HighlightGlow = $highlightGlow
        HatCharm = $hatCharm
        Metrics = $metrics
        IsHotkeyHost = [bool]$IsHotkeyHost
        VisibilityTransitionId = 0
        IsVisibleState = $false
    }
}

function Set-ContextVisibility {
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)][bool]$Visible,
        [switch]$SkipAnimation
    )

    $targetOpacity = if ($Visible) { 1.0 } else { 0.0 }
    $Context.VisibilityTransitionId++
    $transitionId = $Context.VisibilityTransitionId
    $Context.IsVisibleState = $Visible
    $currentOpacity = [double]$Context.Window.Opacity
    $Context.Window.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
    $Context.Window.Opacity = $currentOpacity

    if ($SkipAnimation) {
        $Context.HighlightGlow.Visibility = if ($Visible) { 'Visible' } else { 'Collapsed' }
        $Context.HatCharm.Visibility = if ($Visible) { 'Visible' } else { 'Collapsed' }
        $Context.Window.Opacity = $targetOpacity
        return
    }

    if ($Visible) {
        $Context.HighlightGlow.Visibility = 'Visible'
        $Context.HatCharm.Visibility = 'Visible'
    }

    $fade = New-Object System.Windows.Media.Animation.DoubleAnimation
    $fade.Duration = [System.Windows.Duration]::new($script:fadeDuration)
    $fade.FillBehavior = [System.Windows.Media.Animation.FillBehavior]::Stop
    $fade.From = $currentOpacity
    $fade.To = $targetOpacity

    $Context.Window.Opacity = $targetOpacity

    if (-not $Visible) {
        $localContext = $Context
        $fade.add_Completed({
            if (-not $localContext.IsVisibleState -and $localContext.VisibilityTransitionId -eq $transitionId) {
                $localContext.HighlightGlow.Visibility = 'Collapsed'
                $localContext.HatCharm.Visibility = 'Collapsed'
                $localContext.Window.Opacity = 0
            }
        })
    }

    $Context.Window.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
}

function Show-OnlyContext {
    param(
        $Context,
        [switch]$SkipAnimation
    )

    $targetName = if ($null -eq $Context) { 'none' } else { $Context.Screen.DeviceName }
    Write-StartupLog -Message ("Show-OnlyContext target=" + $targetName + " state=" + $script:state)

    foreach ($candidate in $script:contexts) {
        $shouldShow = $script:state -eq 'Visible' -and $null -ne $Context -and [object]::ReferenceEquals($candidate, $Context)
        Set-ContextVisibility -Context $candidate -Visible $shouldShow -SkipAnimation:$SkipAnimation
    }

    $script:visibleContext = if ($script:state -eq 'Visible') { $Context } else { $null }
}

function Get-ContextForCursor {
    param([Parameter(Mandatory)][ClickorNative+POINT]$CursorPoint)

    foreach ($context in $script:contexts) {
        if ($context.Bounds.Contains($CursorPoint.X, $CursorPoint.Y)) {
            return $context
        }
    }

    return $script:hotkeyHost
}

function Update-OverlayPosition {
    try {
        $cursorPoint = New-Object ClickorNative+POINT
        if (-not [ClickorNative]::GetCursorPos([ref]$cursorPoint)) {
            return $false
        }

        $targetContext = Get-ContextForCursor -CursorPoint $cursorPoint
        if ($null -eq $targetContext) {
            return $false
        }

        if ($script:visibleContext -eq $null -or -not [object]::ReferenceEquals($script:visibleContext, $targetContext)) {
            Show-OnlyContext -Context $targetContext
        }

        $windowPoint = $targetContext.Window.PointFromScreen([System.Windows.Point]::new([double]$cursorPoint.X, [double]$cursorPoint.Y))
        $anchorX = [double]$windowPoint.X + $targetContext.Metrics.CursorOffsetX
        $anchorY = [double]$windowPoint.Y + $targetContext.Metrics.CursorOffsetY
        $hatLeft = [math]::Round($anchorX - ($targetContext.HatCharm.Width / 2))
        $hatTop = [math]::Round($anchorY - ($targetContext.HatCharm.Height / 2))
        $highlight = Get-HighlightBounds -CursorX $anchorX -CursorY $anchorY -Diameter $targetContext.HighlightGlow.Width

        [System.Windows.Controls.Canvas]::SetLeft($targetContext.HighlightGlow, $highlight.Left)
        [System.Windows.Controls.Canvas]::SetTop($targetContext.HighlightGlow, $highlight.Top)
        [System.Windows.Controls.Canvas]::SetLeft($targetContext.HatCharm, $hatLeft)
        [System.Windows.Controls.Canvas]::SetTop($targetContext.HatCharm, $hatTop)
        return $true
    }
    catch {
        Write-StartupLog -Message ('Update-OverlayPosition error: ' + $_.Exception.Message)
        return $false
    }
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

    foreach ($context in $script:contexts) {
        if ($null -ne $context.Window) {
            $context.Window.Close()
        }
    }
}

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(25)
$timer.add_Tick({
    if ($script:state -eq 'Visible') {
        [void](Update-OverlayPosition)
    }
})

$script:messageHook = [System.Windows.Interop.HwndSourceHook]{
    param($hwnd, $msg, $wParam, $lParam, [ref]$handled)

    if ($msg -eq $wmHotKey) {
        switch ($wParam.ToInt32()) {
            9001 {
                $now = [datetime]::UtcNow
                if (($now - $script:lastToggleAt) -lt $script:toggleDebounce) {
                    Write-StartupLog -Message ('Hotkey toggle ignored by debounce')
                    $handled.Value = $true
                    return [IntPtr]::Zero
                }

                $script:lastToggleAt = $now
                $script:state = Get-OverlayStateAfterToggle -CurrentState $script:state
                Write-StartupLog -Message ('Hotkey toggle accepted; next state=' + $script:state)
                if ($script:state -eq 'Visible') {
                    Update-OverlayPosition
                    $timer.Start()
                }
                else {
                    $timer.Stop()
                    Show-OnlyContext -Context $null
                }

                $handled.Value = $true
            }
            9002 {
                Write-StartupLog -Message 'Hotkey exit accepted'
                $handled.Value = $true
                Cleanup-Demo
                if ($null -ne $script:hotkeyHost) {
                    $script:hotkeyHost.Window.Dispatcher.BeginInvokeShutdown([System.Windows.Threading.DispatcherPriority]::Background)
                }
            }
        }
    }

    return [IntPtr]::Zero
}

function Initialize-Context {
    param([Parameter(Mandatory)]$Context)

    Write-StartupLog -Message ("SourceInitialized start: " + $Context.Screen.DeviceName + " host=" + $Context.IsHotkeyHost)
    $interop = New-Object System.Windows.Interop.WindowInteropHelper $Context.Window
    $contextHandle = $interop.Handle
    Set-OverlayWindowStyles -Handle $contextHandle

    if ($Context.IsHotkeyHost) {
        $script:windowHandle = $contextHandle
        $script:hwndSource = [System.Windows.Interop.HwndSource]::FromHwnd($contextHandle)
        if ($null -eq $script:hwndSource) {
            throw 'Failed to initialize the WPF window source.'
        }

        $startupLogPath = $script:startupLogPath
        $onUnhandledException = {
            param($sender, $eventArgs)
            $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'
            Add-Content -Path $startupLogPath -Value ($timestamp + ' DispatcherUnhandledException: ' + $eventArgs.Exception.Message) -Encoding UTF8
            $eventArgs.Handled = $true
        }.GetNewClosure()

        $script:hwndSource.AddHook($script:messageHook)
        $Context.Window.Dispatcher.add_UnhandledException($onUnhandledException)

        if (-not [ClickorNative]::RegisterHotKey($script:windowHandle, $hotkeyToggleId, $modifier, 0x20)) {
            Write-StartupLog -Message ('RegisterHotKey failed: toggle on ' + $Context.Screen.DeviceName)
            throw 'Failed to register Ctrl+Alt+Space.'
        }

        if (-not [ClickorNative]::RegisterHotKey($script:windowHandle, $hotkeyExitId, $modifier, 0x1B)) {
            [void][ClickorNative]::UnregisterHotKey($script:windowHandle, $hotkeyToggleId)
            Write-StartupLog -Message ('RegisterHotKey failed: exit on ' + $Context.Screen.DeviceName)
            throw 'Failed to register Ctrl+Alt+Esc.'
        }

        $script:hotkeysRegistered = $true
    }

    Set-ContextVisibility -Context $Context -Visible $false -SkipAnimation
    Write-StartupLog -Message ('SourceInitialized ok: ' + $Context.Screen.DeviceName)
}

$screens = [System.Windows.Forms.Screen]::AllScreens
$primaryScreen = $screens | Where-Object { $_.Primary } | Select-Object -First 1
if ($null -eq $primaryScreen) {
    $primaryScreen = $screens | Select-Object -First 1
}

foreach ($screen in $screens) {
    $isHotkeyHost = $false
    if ($null -ne $primaryScreen -and $screen.DeviceName -eq $primaryScreen.DeviceName) {
        $isHotkeyHost = $true
    }

    $context = New-OverlayContext -Screen $screen -IsHotkeyHost:$isHotkeyHost
    if ($context.IsHotkeyHost) {
        $script:hotkeyHost = $context
    }

    $script:contexts += $context
}

Show-OnlyContext -Context $null -SkipAnimation
foreach ($context in $script:contexts) {
    $context.Window.Show()
}

try {
    foreach ($context in $script:contexts) {
        Initialize-Context -Context $context
    }
}
catch {
    $script:startupException = $_.Exception
    Write-StartupLog -Message ('Initialize-Context error: ' + $_.Exception.Message)
    Cleanup-Demo
    if ($null -ne $script:hotkeyHost) {
        $script:hotkeyHost.Window.Dispatcher.BeginInvokeShutdown([System.Windows.Threading.DispatcherPriority]::Background)
    }
}

[void][System.Windows.Threading.Dispatcher]::Run()

if ($null -ne $script:startupException) {
    throw $script:startupException
}
