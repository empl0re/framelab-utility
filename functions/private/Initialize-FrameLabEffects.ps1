function Initialize-FrameLabEffects {
    <#
    .SYNOPSIS
        Startup fade-in, slow background gradient sweep, the button hover light and drifting background orbs.
        Set the environment variable FRAMELAB_NO_FX=1 to turn them off. Everything is wrapped so a
        failure can never stop the app opening.
    #>
    if ($env:FRAMELAB_NO_FX) { return }

    # Button hover: a mint light blob inside each button follows the mouse (position set here,
    # grow/shrink and text colour are handled by the button template in the XAML)
    try {
        $buttonMove = [System.Windows.Input.MouseEventHandler]{
            param($sender, $e)
            try {
                $btn = $sender -as [System.Windows.Controls.Button]
                if (-not $btn -or -not $btn.Template) { return }
                $blob = $btn.Template.FindName("GlowBlob", $btn)
                if (-not $blob) { return }
                $pos = $e.GetPosition($btn)
                [System.Windows.Controls.Canvas]::SetLeft($blob, $pos.X - 100)
                [System.Windows.Controls.Canvas]::SetTop($blob, $pos.Y - 100)
            } catch {}
        }
        [System.Windows.EventManager]::RegisterClassHandler([System.Windows.Controls.Button], [System.Windows.UIElement]::MouseMoveEvent, $buttonMove)
    } catch {
        Write-Warning "FrameLab button hover effect skipped: $($_.Exception.Message)"
    }
    # Background glow orbs: soft coloured lights drifting slowly behind the panels
    try {
        $orbRoot = $sync["WPFMainGrid"]
        if ($orbRoot) {
            $orbSpecs = @(
                @{ Size = 560; R = 0x6C; G = 0xE6; B = 0xAA; A = 0x70; Fx = 0.12; Fy = 0.20; Dx = 420;  Dy = 150;  Dur = 17 },
                @{ Size = 660; R = 0x06; G = 0xA5; B = 0xB0; A = 0x78; Fx = 0.72; Fy = 0.30; Dx = -380; Dy = -170; Dur = 21 },
                @{ Size = 500; R = 0x21; G = 0xA6; B = 0x61; A = 0x78; Fx = 0.40; Fy = 0.80; Dx = 330;  Dy = -240; Dur = 15 },
                @{ Size = 420; R = 0x00; G = 0xFF; B = 0xC3; A = 0x48; Fx = 0.88; Fy = 0.85; Dx = -300; Dy = -260; Dur = 24 }
            )
            $orbLayer = New-Object System.Windows.Controls.Canvas
            $orbLayer.IsHitTestVisible = $false
            $orbLayer.ClipToBounds = $true
            [System.Windows.Controls.Grid]::SetRowSpan($orbLayer, 4)
            $orbList = New-Object System.Collections.ArrayList

            foreach ($spec in $orbSpecs) {
                $orb = New-Object System.Windows.Shapes.Ellipse
                $orb.Width = $spec.Size
                $orb.Height = $spec.Size
                $orb.IsHitTestVisible = $false

                $orbBrush = New-Object System.Windows.Media.RadialGradientBrush
                $orbBrush.GradientStops.Add((New-Object System.Windows.Media.GradientStop([System.Windows.Media.Color]::FromArgb([byte]$spec.A, [byte]$spec.R, [byte]$spec.G, [byte]$spec.B), 0)))
                $orbBrush.GradientStops.Add((New-Object System.Windows.Media.GradientStop([System.Windows.Media.Color]::FromArgb([byte][Math]::Floor($spec.A / 3), [byte]$spec.R, [byte]$spec.G, [byte]$spec.B), 0.55)))
                $orbBrush.GradientStops.Add((New-Object System.Windows.Media.GradientStop([System.Windows.Media.Color]::FromArgb(0, [byte]$spec.R, [byte]$spec.G, [byte]$spec.B), 1)))
                $orb.Fill = $orbBrush

                $shift = New-Object System.Windows.Media.TranslateTransform
                $orb.RenderTransform = $shift
                $orbLayer.Children.Add($orb) | Out-Null

                $orbEase = New-Object System.Windows.Media.Animation.SineEase
                $orbEase.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseInOut

                $driftX = New-Object System.Windows.Media.Animation.DoubleAnimation
                $driftX.From = 0
                $driftX.To = $spec.Dx
                $driftX.Duration = [TimeSpan]::FromSeconds($spec.Dur)
                $driftX.AutoReverse = $true
                $driftX.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
                $driftX.EasingFunction = $orbEase

                $driftY = New-Object System.Windows.Media.Animation.DoubleAnimation
                $driftY.From = 0
                $driftY.To = $spec.Dy
                $driftY.Duration = [TimeSpan]::FromSeconds($spec.Dur * 1.35)
                $driftY.AutoReverse = $true
                $driftY.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
                $driftY.EasingFunction = $orbEase

                $shift.BeginAnimation([System.Windows.Media.TranslateTransform]::XProperty, $driftX)
                $shift.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $driftY)
                $orbList.Add([pscustomobject]@{ Orb = $orb; Spec = $spec }) | Out-Null
            }

            $sync["FxOrbs"] = $orbList
            $orbLayer.Add_SizeChanged({
                param($sender, $e)
                try {
                    foreach ($item in $sync["FxOrbs"]) {
                        [System.Windows.Controls.Canvas]::SetLeft($item.Orb, ($sender.ActualWidth * $item.Spec.Fx) - ($item.Spec.Size / 2))
                        [System.Windows.Controls.Canvas]::SetTop($item.Orb, ($sender.ActualHeight * $item.Spec.Fy) - ($item.Spec.Size / 2))
                    }
                } catch {}
            })
            $orbRoot.Children.Insert(0, $orbLayer)
        }
    } catch {
        Write-Warning "FrameLab background orbs skipped: $($_.Exception.Message)"
    }

    try {
        $grid = $sync["WPFMainGrid"]
        if (-not $grid) { return }

        # Start hidden, then fade in once the first frame is drawn
        $grid.Opacity = 0

        $sync["Form"].Add_ContentRendered({
            try {
                $fade = New-Object System.Windows.Media.Animation.DoubleAnimation
                $fade.From = 0
                $fade.To = 1
                $fade.Duration = [TimeSpan]::FromMilliseconds(450)
                $fade.Add_Completed({
                    $sync["WPFMainGrid"].BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
                    $sync["WPFMainGrid"].Opacity = 1
                })
                $sync["WPFMainGrid"].BeginAnimation([System.Windows.UIElement]::OpacityProperty, $fade)
            } catch {
                $sync["WPFMainGrid"].Opacity = 1
            }

            # Background: the gradient slowly sweeps from top-to-bottom towards a diagonal and back
            try {
                $brush = $sync["WPFMainGrid"].Background
                $ease = New-Object System.Windows.Media.Animation.SineEase
                $ease.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseInOut

                $offset = New-Object System.Windows.Media.Animation.DoubleAnimation
                $offset.From = 0.15
                $offset.To = 0.85
                $offset.Duration = [TimeSpan]::FromSeconds(9)
                $offset.AutoReverse = $true
                $offset.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
                $offset.EasingFunction = $ease
                $brush.GradientStops[1].BeginAnimation([System.Windows.Media.GradientStop]::OffsetProperty, $offset)

                $sweep = New-Object System.Windows.Media.Animation.PointAnimation
                $sweep.From = [System.Windows.Point]::new(0, 1)
                $sweep.To = [System.Windows.Point]::new(1, 1)
                $sweep.Duration = [TimeSpan]::FromSeconds(14)
                $sweep.AutoReverse = $true
                $sweep.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
                $sweep.EasingFunction = $ease
                $brush.BeginAnimation([System.Windows.Media.LinearGradientBrush]::EndPointProperty, $sweep)
            } catch {
                Write-Warning "FrameLab background effect skipped: $($_.Exception.Message)"
            }
        })

        # Safety net: never leave the window invisible
        $timer = New-Object System.Windows.Threading.DispatcherTimer
        $timer.Interval = [TimeSpan]::FromSeconds(3)
        $timer.Add_Tick({
            if ($sync["WPFMainGrid"].Opacity -eq 0) {
                $sync["WPFMainGrid"].BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
                $sync["WPFMainGrid"].Opacity = 1
            }
            $this.Stop()
        })
        $timer.Start()
    } catch {
        Write-Warning "FrameLab effects skipped: $($_.Exception.Message)"
        try { $sync["WPFMainGrid"].Opacity = 1 } catch {}
    }
}
