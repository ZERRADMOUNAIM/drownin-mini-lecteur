param([switch]$Check, [switch]$StartInDiscMode)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, System.Runtime.WindowsRuntime

$managerType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager,Windows.Media.Control,ContentType=WindowsRuntime]
$mediaType = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties,Windows.Media.Control,ContentType=WindowsRuntime]
$coverType = [Windows.Storage.Streams.IRandomAccessStreamWithContentType,Windows.Storage.Streams,ContentType=WindowsRuntime]
$randomStreamType = [Windows.Storage.Streams.IRandomAccessStream,Windows.Storage.Streams,ContentType=WindowsRuntime]
$asStream = [System.IO.WindowsRuntimeStreamExtensions].GetMethod('AsStream', [type[]]@($randomStreamType))
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.IsGenericMethodDefinition -and
    $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
} | Select-Object -First 1

function Receive-MediaResult($operation, [type]$resultType) {
    $task = $asTask.MakeGenericMethod($resultType).Invoke($null, @($operation))
    if (!$task.Wait(1000)) { throw 'Windows is not responding.' }
    $task.Result
}

function Find-BraveSession {
    if (!$script:manager) {
        $script:manager = Receive-MediaResult ($managerType::RequestAsync()) $managerType
    }
    $current = $script:manager.GetCurrentSession()
    if ($current -and $current.SourceAppUserModelId -eq 'Brave') { return $current }
    $script:manager.GetSessions() | Where-Object SourceAppUserModelId -EQ 'Brave' | Select-Object -First 1
}

if ($Check) {
    $session = Find-BraveSession
    if (!$session) { throw 'No Brave media session was found.' }
    $track = Receive-MediaResult ($session.TryGetMediaPropertiesAsync()) $mediaType
    $info = $session.GetPlaybackInfo()
    [pscustomobject]@{
        Title = $track.Title; Artist = $track.Artist; Playback = $info.PlaybackStatus
        Previous = $info.Controls.IsPreviousEnabled; Next = $info.Controls.IsNextEnabled
    }
    return
}

$mutex = New-Object System.Threading.Mutex($false, 'Local\MiniLecteurDrownin')
$reopen = [System.Threading.EventWaitHandle]::new(
    $false, [System.Threading.EventResetMode]::AutoReset, 'Local\MiniLecteurDrowninReopen')
if (!$mutex.WaitOne(0)) {
    if (!$StartInDiscMode) { [void]$reopen.Set() }
    $reopen.Dispose()
    $mutex.Dispose()
    return
}
try {
    [xml]$layout = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Drownin Mini Player" xml:lang="en-US" Width="364" Height="148" ResizeMode="NoResize"
        WindowStyle="None" Topmost="True" AllowsTransparency="True" Background="Transparent"
        FontFamily="Segoe UI" ShowInTaskbar="True">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Foreground" Value="#F5F0FA"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Surface" CornerRadius="16" Background="{TemplateBinding Background}"
                    BorderThickness="1" BorderBrush="Transparent">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="BorderBrush" Value="#947BBD"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Surface" Property="BorderBrush" Value="#C9AFF7"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="Surface" Property="Opacity" Value="0.75"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Surface" Property="Opacity" Value="0.38"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Window.ContextMenu>
    <ContextMenu>
      <MenuItem Header="Normal mode"/>
      <MenuItem Header="Compact mode"/>
      <MenuItem Header="Collapse to disc"/>
      <Separator/>
      <MenuItem Header="Close"/>
    </ContextMenu>
  </Window.ContextMenu>
  <Grid>
  <Border x:Name="FullPanel" BorderBrush="#54436D" BorderThickness="1" CornerRadius="18">
    <Border.Background>
      <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
        <GradientStop Color="#2B203A" Offset="0"/>
        <GradientStop Color="#15131C" Offset="0.82"/>
      </LinearGradientBrush>
    </Border.Background>
    <Grid>
    <Grid IsHitTestVisible="False">
      <Grid.Clip><RectangleGeometry Rect="0,0,362,146" RadiusX="17" RadiusY="17"/></Grid.Clip>
      <Image x:Name="FullBackdrop" Source="{Binding Source, ElementName=Cover}" Width="252"
             HorizontalAlignment="Right" Stretch="UniformToFill" Opacity="0.78"
             RenderTransformOrigin="0.5,0.5" RenderOptions.BitmapScalingMode="HighQuality">
        <Image.RenderTransform>
          <TransformGroup>
            <ScaleTransform ScaleX="1.19" ScaleY="1.19"/>
            <TranslateTransform x:Name="BackdropOffset"/>
          </TransformGroup>
        </Image.RenderTransform>
        <Image.Effect><BlurEffect Radius="13"/></Image.Effect>
        <Image.OpacityMask>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
            <GradientStop Color="#00FFFFFF" Offset="0"/>
            <GradientStop Color="#B0FFFFFF" Offset="0.46"/>
            <GradientStop Color="#FFFFFFFF" Offset="0.78"/>
          </LinearGradientBrush>
        </Image.OpacityMask>
      </Image>
      <Border>
        <Border.Background>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#00151220" Offset="0.23"/>
            <GradientStop Color="#80151220" Offset="0.64"/>
            <GradientStop Color="#66151220" Offset="1"/>
          </LinearGradientBrush>
        </Border.Background>
      </Border>
    </Grid>
    <Grid x:Name="MoveArea" Background="Transparent" Margin="12">
      <Grid.RowDefinitions>
        <RowDefinition Height="*"/><RowDefinition Height="22"/>
      </Grid.RowDefinitions>
      <Grid>
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="96"/><ColumnDefinition Width="*"/>
        </Grid.ColumnDefinitions>
        <Grid Width="84" Height="84" HorizontalAlignment="Left" VerticalAlignment="Top">
          <Grid.Clip><RectangleGeometry Rect="0,0,84,84" RadiusX="11" RadiusY="11"/></Grid.Clip>
          <Border Background="#392F4D"/>
          <Path Width="22" Height="24" Stretch="Uniform" Fill="#CEB5F4"
                Data="M 8,4 L 22,0 V 16 C 22,22 13,23 13,18 C 13,15 16,14 19,14 V 6 L 11,8 V 20 C 11,26 2,27 2,22 C 2,19 5,18 8,18 Z"/>
          <Image x:Name="Cover" Stretch="UniformToFill"/>
        </Grid>
        <Grid Grid.Column="1">
          <StackPanel>
            <StackPanel Orientation="Horizontal" Height="20" Margin="0,0,76,0">
              <TextBlock Text="DROWNIN" Foreground="#D2B7F8" FontSize="10" FontWeight="Bold" VerticalAlignment="Center"/>
              <TextBlock Text="Spotify Web" Foreground="#BDB1CE" FontSize="11"
                         Margin="13,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <TextBlock x:Name="TrackTitle" Foreground="#FAF7FF" FontSize="17" FontWeight="SemiBold"
                       TextTrimming="CharacterEllipsis" Margin="0,0,4,0"/>
            <TextBlock x:Name="Artist" Foreground="#BDB1CE" FontSize="12" TextTrimming="CharacterEllipsis"/>
          </StackPanel>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,-6,-3,0">
            <Button x:Name="CompactButton" Width="23" Height="23" ToolTip="Compact mode" AutomationProperties.Name="Compact mode">
              <Path Stroke="#BCB0CA" StrokeThickness="1.3" StrokeLineJoin="Round" Data="M0,0 H11 V8 H0 Z M1,4 H5 V7 H1 Z"/>
            </Button>
            <Button x:Name="DiscButton" Width="23" Height="23" ToolTip="Collapse to disc" AutomationProperties.Name="Collapse to disc">
              <Grid Width="11" Height="11">
                <Ellipse Stroke="#BCB0CA" StrokeThickness="1.3"/>
                <Ellipse Fill="#BCB0CA" Width="2.5" Height="2.5"/>
              </Grid>
            </Button>
            <Button x:Name="CloseButton" Width="23" Height="23" ToolTip="Close" AutomationProperties.Name="Close">
              <Path Stroke="#BCB0CA" StrokeThickness="1.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Data="M0,0 L8,8 M8,0 L0,8"/>
            </Button>
          </StackPanel>
          <StackPanel Orientation="Horizontal" VerticalAlignment="Bottom" Margin="0,0,0,5">
            <Button x:Name="Previous" Width="32" Height="32" IsEnabled="False" ToolTip="Previous track" AutomationProperties.Name="Previous track">
              <Path Fill="#E8DDF5" Data="M0,0 H2 V12 H0 Z M12,0 V12 L3,6 Z"/>
            </Button>
            <Button x:Name="Toggle" Width="32" Height="32" Margin="6,0" IsEnabled="False" Background="#D5B9FF"
                    ToolTip="Play" AutomationProperties.Name="Play">
              <Path x:Name="ToggleGlyph" Fill="#201730" Data="M0,0 L11,7 L0,14 Z"/>
            </Button>
            <Button x:Name="Next" Width="32" Height="32" IsEnabled="False" ToolTip="Next track" AutomationProperties.Name="Next track">
              <Path Fill="#E8DDF5" Data="M0,0 L9,6 L0,12 Z M10,0 H12 V12 H10 Z"/>
            </Button>
          </StackPanel>
        </Grid>
      </Grid>
      <Grid Grid.Row="1">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="36"/><ColumnDefinition Width="*"/><ColumnDefinition Width="36"/>
        </Grid.ColumnDefinitions>
        <TextBlock x:Name="Elapsed" Text="–:–" FontSize="10" Foreground="#BDB1CE" VerticalAlignment="Center"/>
        <ProgressBar x:Name="Progress" Grid.Column="1" Height="4" Maximum="1" AutomationProperties.Name="Track progress">
          <ProgressBar.Template>
            <ControlTemplate TargetType="ProgressBar">
              <Grid ClipToBounds="True">
                <Border x:Name="PART_Track" Background="#4A4058" CornerRadius="2"/>
                <Border x:Name="PART_Indicator" Background="#CAAAF8" CornerRadius="2" HorizontalAlignment="Left"/>
              </Grid>
            </ControlTemplate>
          </ProgressBar.Template>
        </ProgressBar>
        <TextBlock x:Name="Duration" Grid.Column="2" Text="–:–" TextAlignment="Right"
                   FontSize="10" Foreground="#BDB1CE" VerticalAlignment="Center"/>
      </Grid>
    </Grid>
    </Grid>
  </Border>
  <Border x:Name="CompactPanel" Visibility="Collapsed" Background="#1D1826" BorderBrush="#54436D"
          BorderThickness="1" CornerRadius="15" Padding="4">
    <StackPanel Orientation="Horizontal" VerticalAlignment="Center" HorizontalAlignment="Center">
      <Button x:Name="CompactArtButton" Width="40" Height="40" ToolTip="Expand mini player" AutomationProperties.Name="Expand mini player">
        <Grid Width="38" Height="38">
          <Grid.Clip><RectangleGeometry Rect="0,0,38,38" RadiusX="9" RadiusY="9"/></Grid.Clip>
          <Border Background="#392F4D"/>
          <Path Width="13" Height="15" Stretch="Uniform" Fill="#CEB5F4"
                Data="M 8,4 L 22,0 V 16 C 22,22 13,23 13,18 C 13,15 16,14 19,14 V 6 L 11,8 V 20 C 11,26 2,27 2,22 C 2,19 5,18 8,18 Z"/>
          <Image x:Name="CompactCover" Stretch="UniformToFill"/>
        </Grid>
      </Button>
      <Button x:Name="CompactToggle" Width="32" Height="32" Margin="5,0,3,0" IsEnabled="False" Background="#D5B9FF"
              ToolTip="Play" AutomationProperties.Name="Play">
        <Path x:Name="CompactToggleGlyph" Fill="#201730" Data="M0,0 L11,7 L0,14 Z"/>
      </Button>
      <Button x:Name="CompactNext" Width="32" Height="32" IsEnabled="False" ToolTip="Next track" AutomationProperties.Name="Next track">
        <Path Fill="#E8DDF5" Data="M0,0 L9,6 L0,12 Z M10,0 H12 V12 H10 Z"/>
      </Button>
    </StackPanel>
  </Border>
  <Button x:Name="Disc" Width="50" Height="50" Visibility="Collapsed" Background="Transparent"
          ToolTip="Reopen mini player" AutomationProperties.Name="Reopen mini player">
    <Button.Template>
      <ControlTemplate TargetType="Button">
        <Grid>
          <Ellipse x:Name="Rim" Fill="#201829" Stroke="#9275B8" StrokeThickness="1.5"/>
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Rim" Property="Stroke" Value="#E1C9FF"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Rim" Property="Stroke" Value="#E1C9FF"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Button.Template>
    <Grid Width="40" Height="40">
      <Grid.Clip><EllipseGeometry Center="20,20" RadiusX="20" RadiusY="20"/></Grid.Clip>
      <Ellipse Fill="#392F4D"/>
      <Ellipse Width="30" Height="30" Stroke="#826C9E" StrokeThickness="1"/>
      <Ellipse Width="24" Height="24" Stroke="#826C9E" StrokeThickness="1"/>
      <Image x:Name="DiscCover" Stretch="UniformToFill"/>
      <Ellipse Width="10" Height="10" Fill="#22192E" Stroke="#DFC7FF" StrokeThickness="1.2"/>
    </Grid>
  </Button>
  </Grid>
</Window>
'@
    $window = [Windows.Markup.XamlReader]::Load([System.Xml.XmlNodeReader]::new($layout))
    foreach ($name in 'FullPanel','CompactPanel','Disc','CloseButton','CompactButton','DiscButton','MoveArea',
        'TrackTitle','Artist','Cover','FullBackdrop','BackdropOffset','CompactCover','DiscCover','Previous','Toggle','ToggleGlyph','Next',
        'CompactArtButton','CompactToggle','CompactToggleGlyph','CompactNext','Elapsed','Duration','Progress') {
        Set-Variable -Name $name -Value $window.FindName($name)
    }
    $screen = [System.Windows.SystemParameters]::WorkArea
    $window.Left = $screen.Right - $window.Width - 18
    $window.Top = $screen.Bottom - $window.Height - 18
    $MoveArea.Add_MouseLeftButtonDown({ if ($_.ButtonState -eq 'Pressed') { $window.DragMove() } })
    $CompactPanel.Add_MouseLeftButtonDown({ if ($_.ButtonState -eq 'Pressed') { $window.DragMove() } })
    $CloseButton.Add_Click({ $window.Close() })
    $script:mode = 'Full'
    $script:expandedMode = 'Full'

    function Set-PlayerMode([string]$mode) {
        if ($mode -eq $script:mode) { return }
        $right = $window.Left + $window.Width
        $bottom = $window.Top + $window.Height
        if ($mode -ne 'Disc') { $script:expandedMode = $mode }
        $script:mode = $mode
        $width, $height = switch ($mode) {
            'Full' { 364; 148 }
            'Compact' { 126; 50 }
            'Disc' { 50; 50 }
        }
        $FullPanel.Visibility = if ($mode -eq 'Full') { 'Visible' } else { 'Collapsed' }
        $CompactPanel.Visibility = if ($mode -eq 'Compact') { 'Visible' } else { 'Collapsed' }
        $Disc.Visibility = if ($mode -eq 'Disc') { 'Visible' } else { 'Collapsed' }
        $window.Width = $width
        $window.Height = $height
        $window.Left = [Math]::Max([System.Windows.SystemParameters]::VirtualScreenLeft, $right - $width)
        $window.Top = [Math]::Max([System.Windows.SystemParameters]::VirtualScreenTop, $bottom - $height)
    }

    function Request-AutoCollapse {
        [void]$window.Dispatcher.BeginInvoke([System.Windows.Threading.DispatcherPriority]::Background, [Action]{
            if ($window.IsVisible -and !$window.IsActive -and !$window.ContextMenu.IsOpen) {
                Set-PlayerMode 'Disc'
            }
        })
    }

    $window.Add_Deactivated({ Request-AutoCollapse })
    $window.ContextMenu.Add_Closed({ Request-AutoCollapse })
    $CompactButton.Add_Click({ Set-PlayerMode 'Compact' })
    $DiscButton.Add_Click({ Set-PlayerMode 'Disc' })
    $CompactArtButton.Add_Click({ Set-PlayerMode 'Full' })
    $Disc.Add_PreviewMouseLeftButtonDown({
        $script:discPress = $_.GetPosition($Disc)
        $script:discDragged = $false
    })
    $Disc.Add_PreviewMouseMove({
        if ($_.LeftButton -ne 'Pressed' -or !$script:discPress -or $script:discDragged) { return }
        $point = $_.GetPosition($Disc)
        if ([Math]::Abs($point.X - $script:discPress.X) -gt [System.Windows.SystemParameters]::MinimumHorizontalDragDistance -or
            [Math]::Abs($point.Y - $script:discPress.Y) -gt [System.Windows.SystemParameters]::MinimumVerticalDragDistance) {
            $script:discDragged = $true
            $Disc.ReleaseMouseCapture()
            $window.DragMove()
            $script:discPress = $null
            $script:discDragged = $false
        }
    })
    $Disc.Add_Click({ if (!$script:discDragged) { Set-PlayerMode $script:expandedMode } })
    $window.ContextMenu.Items[0].Add_Click({ Set-PlayerMode 'Full' })
    $window.ContextMenu.Items[1].Add_Click({ Set-PlayerMode 'Compact' })
    $window.ContextMenu.Items[2].Add_Click({ Set-PlayerMode 'Disc' })
    $window.ContextMenu.Items[4].Add_Click({ $window.Close() })

    $ease = [System.Windows.Media.Animation.SineEase]::new()
    $ease.EasingMode = 'EaseInOut'
    $panX = [System.Windows.Media.Animation.DoubleAnimation]::new(
        -12, 12, [System.Windows.Duration]::new([TimeSpan]::FromSeconds(2.1)))
    $panY = [System.Windows.Media.Animation.DoubleAnimation]::new(
        -8, 8, [System.Windows.Duration]::new([TimeSpan]::FromSeconds(2.7)))
    foreach ($pan in $panX, $panY) {
        $pan.AutoReverse = $true
        $pan.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
        $pan.EasingFunction = $ease
        $pan.Freeze()
    }
    $script:backdropPlaying = $false
    $script:backdropMoving = $false

    function Update-BackdropMotion {
        $moving = $script:backdropPlaying -and $FullBackdrop.IsVisible -and $null -ne $Cover.Source
        if ($moving -eq $script:backdropMoving) { return }
        $script:backdropMoving = $moving
        $xProperty = [System.Windows.Media.TranslateTransform]::XProperty
        $yProperty = [System.Windows.Media.TranslateTransform]::YProperty
        if ($moving) {
            $BackdropOffset.BeginAnimation($xProperty, $panX)
            $BackdropOffset.BeginAnimation($yProperty, $panY)
        } else {
            $BackdropOffset.BeginAnimation($xProperty, $null)
            $BackdropOffset.BeginAnimation($yProperty, $null)
        }
    }

    $FullBackdrop.Add_IsVisibleChanged({ Update-BackdropMotion })

    function Update-Cover($track) {
        $key = @($track.Title, $track.Artist, $track.AlbumTitle) -join [char]31
        if ($key -eq $script:coverKey) { return }
        $Cover.Source = $CompactCover.Source = $DiscCover.Source = $null
        if (!$track.Thumbnail) { return }
        $script:coverKey = $key
        try {
            $thumbnail = Receive-MediaResult ($track.Thumbnail.OpenReadAsync()) $coverType
            $stream = $asStream.Invoke($null, [object[]]@($thumbnail))
            try {
                $bitmap = [System.Windows.Media.Imaging.BitmapImage]::new()
                $bitmap.BeginInit()
                $bitmap.CacheOption = 'OnLoad'
                $bitmap.DecodePixelWidth = 168
                $bitmap.StreamSource = $stream
                $bitmap.EndInit()
                $bitmap.Freeze()
                $Cover.Source = $CompactCover.Source = $DiscCover.Source = $bitmap
            } finally {
                $stream.Dispose()
            }
        } catch {
            $Cover.Source = $CompactCover.Source = $DiscCover.Source = $null
        }
    }

    function Update-Timeline($timeline, $info, [bool]$isPlaying) {
        $length = ($timeline.EndTime - $timeline.StartTime).TotalSeconds
        if ($length -le 0) {
            $Elapsed.Text = $Duration.Text = '–:–'
            $Progress.Value = 0
            return
        }
        $seconds = ($timeline.Position - $timeline.StartTime).TotalSeconds
        if ($isPlaying) {
            $rate = if ($info.PlaybackRate -gt 0) { $info.PlaybackRate } else { 1 }
            $seconds += [Math]::Max(0, ([DateTimeOffset]::UtcNow - $timeline.LastUpdatedTime).TotalSeconds) * $rate
        }
        $seconds = [Math]::Max(0, [Math]::Min($length, $seconds))
        $Progress.Value = $seconds / $length
        $Elapsed.Text = '{0}:{1:00}' -f [Math]::Floor($seconds / 60), ([Math]::Floor($seconds) % 60)
        $Duration.Text = '{0}:{1:00}' -f [Math]::Floor($length / 60), ([Math]::Floor($length) % 60)
    }

    function Reset-Display {
        $script:coverKey = $null
        $script:backdropPlaying = $false
        $Cover.Source = $CompactCover.Source = $DiscCover.Source = $null
        Update-BackdropMotion
        $Progress.Value = 0
        $Elapsed.Text = $Duration.Text = '–:–'
        $ToggleGlyph.Data = $CompactToggleGlyph.Data = [System.Windows.Media.Geometry]::Parse('M0,0 L11,7 L0,14 Z')
        $Toggle.ToolTip = $CompactToggle.ToolTip = 'Play'
        [System.Windows.Automation.AutomationProperties]::SetName($Toggle, 'Play')
        [System.Windows.Automation.AutomationProperties]::SetName($CompactToggle, 'Play')
        $Previous.IsEnabled = $Toggle.IsEnabled = $Next.IsEnabled = $false
        $CompactToggle.IsEnabled = $CompactNext.IsEnabled = $false
    }

    function Update-Player {
        try {
            $script:session = Find-BraveSession
            if (!$script:session) {
                $TrackTitle.Text = 'Waiting for Spotify'
                $Artist.Text = 'Play a track in Brave.'
                Reset-Display
                return
            }
            $track = Receive-MediaResult ($script:session.TryGetMediaPropertiesAsync()) $mediaType
            $info = $script:session.GetPlaybackInfo()
            $controls = $info.Controls
            $isPlaying = $info.PlaybackStatus -eq 'Playing'
            $TrackTitle.Text = if ($track.Title) { $track.Title } else { 'Playing in Brave' }
            $TrackTitle.ToolTip = $TrackTitle.Text
            $Artist.Text = $track.Artist
            $label = if ($isPlaying) { 'Pause' } else { 'Play' }
            $icon = if ($isPlaying) { 'M0,0 H4 V14 H0 Z M8,0 H12 V14 H8 Z' } else { 'M0,0 L11,7 L0,14 Z' }
            $ToggleGlyph.Data = $CompactToggleGlyph.Data = [System.Windows.Media.Geometry]::Parse($icon)
            $Toggle.ToolTip = $CompactToggle.ToolTip = $label
            [System.Windows.Automation.AutomationProperties]::SetName($Toggle, $label)
            [System.Windows.Automation.AutomationProperties]::SetName($CompactToggle, $label)
            $Previous.IsEnabled = $controls.IsPreviousEnabled
            $Next.IsEnabled = $CompactNext.IsEnabled = $controls.IsNextEnabled
            $Toggle.IsEnabled = $CompactToggle.IsEnabled = $controls.IsPlayPauseToggleEnabled -or
                ($isPlaying -and $controls.IsPauseEnabled) -or (!$isPlaying -and $controls.IsPlayEnabled)
            Update-Timeline ($script:session.GetTimelineProperties()) $info $isPlaying
            Update-Cover $track
            $script:backdropPlaying = $isPlaying
            Update-BackdropMotion
        } catch {
            $script:manager = $script:session = $null
            $TrackTitle.Text = 'Connecting to Brave…'
            $Artist.Text = ''
            Reset-Display
        }
    }

    function Send-PlayerCommand([string]$command) {
        $session = $script:session
        if (!$session) { return }
        try {
            $operation = switch ($command) {
                'Previous' { $session.TrySkipPreviousAsync() }
                'Next' { $session.TrySkipNextAsync() }
                'Toggle' {
                    $info = $session.GetPlaybackInfo()
                    if ($info.Controls.IsPlayPauseToggleEnabled) {
                        $session.TryTogglePlayPauseAsync()
                    } elseif ($info.PlaybackStatus -eq 'Playing') {
                        $session.TryPauseAsync()
                    } else {
                        $session.TryPlayAsync()
                    }
                }
            }
            if (!(Receive-MediaResult $operation ([bool]))) { $Artist.Text = 'Playback control unavailable in Brave.' }
        } catch {
            $Artist.Text = 'Playback control unavailable in Brave.'
        }
    }

    $Previous.Add_Click({ Send-PlayerCommand 'Previous' })
    $Toggle.Add_Click({ Send-PlayerCommand 'Toggle' })
    $Next.Add_Click({ Send-PlayerCommand 'Next' })
    $CompactToggle.Add_Click({ Send-PlayerCommand 'Toggle' })
    $CompactNext.Add_Click({ Send-PlayerCommand 'Next' })
    $timer = [System.Windows.Threading.DispatcherTimer]::new()
    $timer.Interval = [TimeSpan]::FromMilliseconds(650)
    $timer.Add_Tick({
        if ($reopen.WaitOne(0)) {
            Set-PlayerMode $script:expandedMode
            [void]$window.Activate()
        }
        Update-Player
    })
    $window.Add_Closed({ $timer.Stop() })
    if ($StartInDiscMode) {
        $window.ShowActivated = $false
        Set-PlayerMode 'Disc'
    }
    Update-Player
    $timer.Start()
    [void]$window.ShowDialog()
} catch {
    [void][System.Windows.MessageBox]::Show($_.Exception.Message, 'Drownin Mini Player')
} finally {
    $reopen.Dispose()
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
