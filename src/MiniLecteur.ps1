param([switch]$Check, [switch]$StartInDiscMode)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework

if ($Check) {
    if (!('PlaylistBridge' -as [type])) {
        [void][Reflection.Assembly]::LoadFrom((Join-Path $PSScriptRoot '..\dist\Drownin-Mini-Lecteur.exe'))
    }
    $reply = [PlaylistBridge]::Send('{"action":"status"}').GetAwaiter().GetResult() | ConvertFrom-Json
    if ($reply.error) { throw [string]$reply.error }
    $reply.player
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
    <Style x:Key="PlayerButtonStyle" TargetType="Button">
      <Setter Property="Foreground" Value="#F5F0FA"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="HorizontalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Surface" CornerRadius="16" Background="{TemplateBinding Background}"
                    BorderThickness="1" BorderBrush="Transparent">
              <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/>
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
    <Style TargetType="Button" BasedOn="{StaticResource PlayerButtonStyle}"/>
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
  <Grid x:Name="FullPanel">
    <Grid.RowDefinitions><RowDefinition Height="148"/><RowDefinition Height="*"/></Grid.RowDefinitions>
  <Border BorderBrush="#54436D" BorderThickness="1" CornerRadius="18">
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
          <Button x:Name="PlaylistToggle" Content="Playlist" Width="66" Height="28" HorizontalAlignment="Right"
                  VerticalAlignment="Bottom" Margin="0,0,0,7" Background="#49405D" FontSize="12"
                  ToolTip="Show the playlist open in Brave"/>
        </Grid>
      </Grid>
      <Grid Grid.Row="1">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="36"/><ColumnDefinition Width="*"/><ColumnDefinition Width="36"/>
        </Grid.ColumnDefinitions>
        <TextBlock x:Name="Elapsed" Text="–:–" FontSize="10" Foreground="#BDB1CE" VerticalAlignment="Center"/>
        <Slider x:Name="Progress" Grid.Column="1" Height="18" Minimum="0" Maximum="1" IsMoveToPointEnabled="True"
                IsEnabled="False" SmallChange="5" LargeChange="15" ToolTip="Seek within this track"
                AutomationProperties.Name="Playback position">
          <Slider.Template>
            <ControlTemplate TargetType="Slider">
              <Border Background="Transparent">
                <Track x:Name="PART_Track">
                  <Track.DecreaseRepeatButton>
                    <RepeatButton Command="{x:Static Slider.DecreaseLarge}" Focusable="False">
                      <RepeatButton.Template>
                        <ControlTemplate TargetType="RepeatButton">
                          <Grid Background="Transparent"><Border Height="4" CornerRadius="2" Background="#CAAAF8"/></Grid>
                        </ControlTemplate>
                      </RepeatButton.Template>
                    </RepeatButton>
                  </Track.DecreaseRepeatButton>
                  <Track.Thumb>
                    <Thumb Width="12" Height="18" Cursor="Hand">
                      <Thumb.Template>
                        <ControlTemplate TargetType="Thumb">
                          <Border Background="Transparent"><Ellipse Width="9" Height="9" Fill="#D5B9FF"/></Border>
                        </ControlTemplate>
                      </Thumb.Template>
                    </Thumb>
                  </Track.Thumb>
                  <Track.IncreaseRepeatButton>
                    <RepeatButton Command="{x:Static Slider.IncreaseLarge}" Focusable="False">
                      <RepeatButton.Template>
                        <ControlTemplate TargetType="RepeatButton">
                          <Grid Background="Transparent"><Border Height="4" CornerRadius="2" Background="#4A4058"/></Grid>
                        </ControlTemplate>
                      </RepeatButton.Template>
                    </RepeatButton>
                  </Track.IncreaseRepeatButton>
                </Track>
              </Border>
            </ControlTemplate>
          </Slider.Template>
        </Slider>
        <TextBlock x:Name="Duration" Grid.Column="2" Text="–:–" TextAlignment="Right"
                   FontSize="10" Foreground="#BDB1CE" VerticalAlignment="Center"/>
      </Grid>
    </Grid>
    </Grid>
  </Border>
  <Border x:Name="PlaylistPanel" Grid.Row="1" Margin="0,7,0,0" Padding="11,10,9,8" Visibility="Collapsed"
          CornerRadius="16" Background="#191520" BorderBrush="#54436D" BorderThickness="1">
    <DockPanel>
      <Grid DockPanel.Dock="Top" Margin="0,0,0,4">
        <Button x:Name="PlaylistRefresh" Content="Refresh" Width="60" Height="25" HorizontalAlignment="Right"
                Background="#373047" FontSize="11"/>
        <TextBlock x:Name="PlaylistTitle" Text="Playlist" Foreground="#F8EFFF" FontSize="17" FontWeight="SemiBold"
                   TextTrimming="CharacterEllipsis" Margin="0,0,68,0" VerticalAlignment="Center"/>
      </Grid>
      <Button x:Name="PlaylistCurrent" DockPanel.Dock="Top" Background="#352849" Height="28"
              HorizontalContentAlignment="Stretch" Margin="0,1,4,5" ToolTip="Jump to the current track">
        <TextBlock x:Name="PlaylistCurrentText" Text="Waiting for Spotify" Margin="8,0"
                   FontSize="11" TextTrimming="CharacterEllipsis"/>
      </Button>
      <Border DockPanel.Dock="Top" Margin="0,0,4,4" CornerRadius="8" BorderThickness="1"
              BorderBrush="#57476D" Background="#241D31">
        <Grid Height="30">
          <Grid.ColumnDefinitions><ColumnDefinition Width="27"/><ColumnDefinition Width="*"/><ColumnDefinition Width="25"/></Grid.ColumnDefinitions>
          <Path Stroke="#C4B0DC" StrokeThickness="1.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                HorizontalAlignment="Center" VerticalAlignment="Center" Data="M7,4 A3,3 0 1 1 1,4 A3,3 0 1 1 7,4 M6,6 L10,10"/>
          <TextBox x:Name="PlaylistSearch" Grid.Column="1" Padding="0" BorderThickness="0"
                   Background="Transparent" Foreground="#F8EFFF" CaretBrush="#F8EFFF" SelectionBrush="#7956AC"
                   FontSize="12" VerticalContentAlignment="Center" AutomationProperties.Name="Search by title or artist"/>
          <TextBlock Grid.Column="1" Text="Search by title or artist" Foreground="#B4A5C9"
                     FontSize="12" VerticalAlignment="Center" IsHitTestVisible="False">
            <TextBlock.Style>
              <Style TargetType="TextBlock">
                <Setter Property="Visibility" Value="Collapsed"/>
                <Style.Triggers>
                  <DataTrigger Binding="{Binding Text, ElementName=PlaylistSearch}" Value="">
                    <Setter Property="Visibility" Value="Visible"/>
                  </DataTrigger>
                </Style.Triggers>
              </Style>
            </TextBlock.Style>
          </TextBlock>
          <Button x:Name="PlaylistSearchClear" Grid.Column="2" Width="23" Height="23" Content="×"
                  FontSize="15" Visibility="Collapsed" ToolTip="Clear search" AutomationProperties.Name="Clear search"/>
        </Grid>
      </Border>
      <TextBlock x:Name="PlaylistStatus" DockPanel.Dock="Bottom" Foreground="#C7BBD7" FontSize="11"
                 TextWrapping="Wrap" Margin="5,4"/>
      <TextBlock x:Name="PlaylistSearchStatus" DockPanel.Dock="Bottom" Foreground="#D5B9FF" FontSize="11"
                 Visibility="Collapsed" Margin="5,2"/>
      <Button x:Name="PlaylistMore" DockPanel.Dock="Bottom" Content="Load more" Height="23" Visibility="Collapsed"
              Background="#373047" Margin="0,3,0,0"/>
      <ScrollViewer x:Name="PlaylistScroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"
                    PanningMode="VerticalOnly" AutomationProperties.Name="Playlist tracks">
        <ScrollViewer.Resources>
          <Style TargetType="ScrollBar">
            <Setter Property="Width" Value="10"/>
            <Setter Property="Template">
              <Setter.Value>
                <ControlTemplate TargetType="ScrollBar">
                  <Border Background="#2C2437" CornerRadius="5" Padding="2,1">
                    <Track x:Name="PART_Track" IsDirectionReversed="True">
                      <Track.DecreaseRepeatButton>
                        <RepeatButton Command="{x:Static ScrollBar.PageUpCommand}" Opacity="0" Focusable="False"/>
                      </Track.DecreaseRepeatButton>
                      <Track.Thumb>
                        <Thumb MinHeight="24">
                          <Thumb.Template>
                            <ControlTemplate TargetType="Thumb">
                              <Border x:Name="ScrollThumb" Background="#9576C4" CornerRadius="3"/>
                              <ControlTemplate.Triggers>
                                <Trigger Property="IsMouseOver" Value="True">
                                  <Setter TargetName="ScrollThumb" Property="Background" Value="#D5B9FF"/>
                                </Trigger>
                              </ControlTemplate.Triggers>
                            </ControlTemplate>
                          </Thumb.Template>
                        </Thumb>
                      </Track.Thumb>
                      <Track.IncreaseRepeatButton>
                        <RepeatButton Command="{x:Static ScrollBar.PageDownCommand}" Opacity="0" Focusable="False"/>
                      </Track.IncreaseRepeatButton>
                    </Track>
                  </Border>
                </ControlTemplate>
              </Setter.Value>
            </Setter>
          </Style>
        </ScrollViewer.Resources>
        <ItemsControl x:Name="PlaylistItems">
          <ItemsControl.ItemTemplate>
            <DataTemplate>
              <Button Tag="{Binding}" HorizontalContentAlignment="Stretch" Height="43" Margin="0,2,6,2"
                      AutomationProperties.Name="{Binding Title}">
                <Button.Style>
                  <Style TargetType="Button" BasedOn="{StaticResource PlayerButtonStyle}">
                    <Setter Property="Background" Value="#262031"/>
                    <Style.Triggers>
                      <DataTrigger Binding="{Binding IsCurrent}" Value="True">
                        <Setter Property="Background" Value="#513D73"/>
                        <Setter Property="AutomationProperties.HelpText" Value="Current Spotify track"/>
                      </DataTrigger>
                    </Style.Triggers>
                  </Style>
                </Button.Style>
                <Grid Margin="8,0">
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="29"/><ColumnDefinition Width="*"/><ColumnDefinition Width="33"/>
                  </Grid.ColumnDefinitions>
                  <TextBlock Text="{Binding Number}" Foreground="#AD9BC7" FontSize="10" VerticalAlignment="Center"/>
                  <StackPanel Grid.Column="1" Margin="0,0,4,0">
                    <TextBlock Text="{Binding Title}" Foreground="#F8EFFF" FontSize="12" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                    <TextBlock Text="{Binding Artist}" Foreground="#C7BBD7" FontSize="11" TextTrimming="CharacterEllipsis"/>
                  </StackPanel>
                  <Path x:Name="RowPlay" Grid.Column="2" Fill="#D5B9FF" Data="M0,0 L8,5 L0,10 Z"
                        VerticalAlignment="Center" HorizontalAlignment="Center"/>
                  <TextBlock x:Name="RowCurrent" Grid.Column="2" Text="NOW" Foreground="#E1CEFF" FontSize="9"
                             FontWeight="SemiBold" VerticalAlignment="Center" HorizontalAlignment="Center" Visibility="Collapsed"/>
                </Grid>
              </Button>
              <DataTemplate.Triggers>
                <DataTrigger Binding="{Binding IsCurrent}" Value="True">
                  <Setter TargetName="RowPlay" Property="Visibility" Value="Collapsed"/>
                  <Setter TargetName="RowCurrent" Property="Visibility" Value="Visible"/>
                </DataTrigger>
              </DataTemplate.Triggers>
            </DataTemplate>
          </ItemsControl.ItemTemplate>
        </ItemsControl>
      </ScrollViewer>
    </DockPanel>
  </Border>
  </Grid>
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
        'CompactArtButton','CompactToggle','CompactToggleGlyph','CompactNext','Elapsed','Duration','Progress',
        'PlaylistToggle','PlaylistPanel','PlaylistTitle','PlaylistItems','PlaylistStatus','PlaylistRefresh','PlaylistMore','PlaylistScroll',
        'PlaylistCurrent','PlaylistCurrentText','PlaylistSearch','PlaylistSearchClear','PlaylistSearchStatus') {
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
        $PlaylistPanel.Visibility = 'Collapsed'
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

    $playlistRows = [System.Collections.ObjectModel.ObservableCollection[object]]::new()
    $playlistView = [System.Windows.Data.CollectionViewSource]::GetDefaultView($playlistRows)
    $PlaylistItems.ItemsSource = $playlistView

    function Update-PlaylistSelection {
        $playingTrack = $script:currentPlayer
        $key = @($playingTrack.title, $playingTrack.artist, $playlistRows.Count, $script:chosenPlaylistIndex) -join [char]31
        if ($key -eq $script:playlistHighlightKey) { return }
        $script:playlistHighlightKey = $key
        $index = $null
        $fallback = $null
        $titleMatches = 0
        if ($playingTrack.title) {
            $first = $null
            $titleKey = Get-TrackKey $playingTrack.title
            $artistKey = Get-TrackKey $playingTrack.artist
            foreach ($row in $playlistRows) {
                if ((Get-TrackKey $row.Title) -ne $titleKey) { continue }
                $fallback = $row.Index
                $titleMatches++
                if ($artistKey -and (Get-TrackKey $row.Artist) -ne $artistKey) { continue }
                if ($null -eq $first) { $first = $row.Index }
                if ($row.Index -eq $script:chosenPlaylistIndex) { $index = $row.Index; break }
            }
            if ($null -eq $index) { $index = $first }
            if ($null -eq $index -and $titleMatches -eq 1) { $index = $fallback }
        }
        foreach ($row in $playlistRows) { $row.IsCurrent = ($null -ne $index -and $row.Index -eq $index) }
        $script:currentPlaylistIndex = $index
        $PlaylistCurrentText.Text = if ($playingTrack.title) { "Now playing · $($playingTrack.title)" } else { 'Waiting for Spotify' }
        $PlaylistCurrent.ToolTip = if ($null -ne $index) { 'Jump to the current track' } else { 'Current Spotify track' }
    }

    function Get-TrackKey([string]$value) {
        if (!$value) { return '' }
        [regex]::Replace($value.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD), '[^\p{L}\p{Nd}]', '')
    }

    function Update-PlaylistSearchStatus {
        $PlaylistSearchStatus.Visibility = if ($script:searchTerms.Count) { 'Visible' } else { 'Collapsed' }
        if ($script:searchTerms.Count) {
            $PlaylistSearchStatus.Text = switch ($playlistView.Count) {
                0 {
                    if ($script:playlistPage -and $script:playlistPage.next -ge $script:playlistPage.total) { 'No matching tracks' }
                    else { 'No matches in loaded tracks' }
                }
                1 { '1 match' }
                default { "$($playlistView.Count) matches" }
            }
        }
    }

    $PlaylistSearch.Add_TextChanged({
        $script:searchTerms = @($PlaylistSearch.Text -split '\s+' | ForEach-Object { Get-TrackKey $_ } | Where-Object { $_ })
        $PlaylistSearchClear.Visibility = if ($PlaylistSearch.Text) { 'Visible' } else { 'Collapsed' }
        $playlistView.Filter = if ($script:searchTerms.Count) {
            [Predicate[object]]{
                param($track)
                $searchable = "$(Get-TrackKey $track.Title) $(Get-TrackKey $track.Artist)"
                foreach ($term in $script:searchTerms) {
                    if (!$searchable.Contains($term)) { return $false }
                }
                return $true
            }
        } else { $null }
        $PlaylistScroll.ScrollToTop()
        Update-PlaylistSearchStatus
    })
    $PlaylistSearchClear.Add_Click({
        $PlaylistSearch.Clear()
        [void]$PlaylistSearch.Focus()
    })
    $PlaylistSearch.Add_PreviewKeyDown({
        if ($_.Key -eq 'Escape' -and $PlaylistSearch.Text) {
            $PlaylistSearch.Clear()
            $_.Handled = $true
        }
    })

    $PlaylistCurrent.Add_Click({
        if ($null -eq $script:currentPlaylistIndex) { return }
        $item = $playlistRows | Where-Object Index -EQ $script:currentPlaylistIndex | Select-Object -First 1
        if ($item -and !$playlistView.Contains($item)) {
            $PlaylistSearch.Clear()
            $PlaylistItems.UpdateLayout()
        }
        $container = $PlaylistItems.ItemContainerGenerator.ContainerFromItem($item)
        if ($container) { $container.BringIntoView() }
    })

    function Set-PlaylistOpen([bool]$open) {
        $bottom = $window.Top + $window.Height
        $PlaylistPanel.Visibility = if ($open) { 'Visible' } else { 'Collapsed' }
        $window.Height = if ($open) { 434 } else { 148 }
        $window.Top = [Math]::Max([System.Windows.SystemParameters]::VirtualScreenTop, $bottom - $window.Height)
    }

    function Request-Playlist([hashtable]$request, [string]$activity) {
        if ($script:playlistTask) {
            if (($script:playlistAction -eq 'status' -and $request.action -ne 'status') -or
                $request.action -eq 'seek' -or ($script:playlistAction -eq 'list' -and $request.action -in 'play','control')) {
                $script:pendingRequest = $request
                $script:pendingActivity = $activity
            }
            return
        }
        try {
            $script:playlistTask = [PlaylistBridge]::Send(($request | ConvertTo-Json -Compress))
            $script:playlistAction = $request.action
            if ($request.action -eq 'list') { $script:playlistRequestedStart = [int]$request.start }
            if ($request.action -eq 'play') { $script:chosenPlaylistIndex = $request.index }
            if ($activity) {
                $PlaylistStatus.Text = $activity
                $PlaylistRefresh.IsEnabled = $PlaylistMore.IsEnabled = $false
            }
        } catch {
            $PlaylistStatus.Text = $_.Exception.GetBaseException().Message
        }
    }

    function Refresh-Playlist {
        if ($script:playlistTask -and $script:playlistAction -ne 'status') { return }
        $playlistRows.Clear()
        $PlaylistScroll.ScrollToTop()
        $script:chosenPlaylistIndex = $null
        $script:playlistPage = $null
        $script:continuePlaylist = $false
        $script:playlistHighlightKey = $null
        $PlaylistTitle.Text = 'Playlist'
        $PlaylistMore.Visibility = 'Collapsed'
        Update-PlaylistSearchStatus
        Request-Playlist @{action='list'; start=0} 'Reading Spotify playlist…'
    }

    function Receive-Playlist {
        if (!$script:playlistTask -or !$script:playlistTask.IsCompleted) { return }
        try {
            $reply = $script:playlistTask.GetAwaiter().GetResult() | ConvertFrom-Json
            if ($reply.error) { throw [string]$reply.error }
            if ($script:playlistAction -eq 'list') {
                $script:playlistPage = $reply
                $PlaylistTitle.Text = $reply.title
                foreach ($track in $reply.tracks) {
                    $playlistRows.Add([PlaylistTrack]::new($track.title, $track.artist, [int]$track.index, $track.id))
                }
                Update-PlaylistSelection
                Update-PlaylistSearchStatus
                $PlaylistStatus.Text = if ($reply.total) { "$($playlistRows.Count) of $($reply.total) tracks" } else { 'This playlist is empty.' }
                $PlaylistMore.Visibility = if ($reply.next -lt $reply.total) { 'Visible' } else { 'Collapsed' }
                $script:continuePlaylist = $reply.next -lt $reply.total -and $reply.next -gt $script:playlistRequestedStart
            } else {
                Update-Player $reply.player
            }
            if ($script:playlistAction -eq 'play') {
                $PlaylistStatus.Text = "Playing $($reply.title)"
            }
        } catch {
            $message = $_.Exception.GetBaseException().Message
            switch ($script:playlistAction) {
                'status' {
                    Update-Player $null
                    $Artist.Text = 'Check the Drownin extension in Brave.'
                    $Artist.ToolTip = $message
                }
                'control' { $Artist.ToolTip = $message }
                'seek' { $Progress.ToolTip = $message }
                default { $PlaylistStatus.Text = $message }
            }
        } finally {
            $script:playlistTask = $null
            $PlaylistItems.IsEnabled = $PlaylistRefresh.IsEnabled = $PlaylistMore.IsEnabled = $true
        }
        if ($script:pendingRequest) {
            $request = $script:pendingRequest
            $script:pendingRequest = $null
            Request-Playlist $request $script:pendingActivity
        }
    }

    $PlaylistToggle.Add_Click({
        $open = $PlaylistPanel.Visibility -ne 'Visible'
        Set-PlaylistOpen $open
        if ($open) { Refresh-Playlist }
    })
    $PlaylistRefresh.Add_Click({ Refresh-Playlist })
    function Load-NextPlaylistPage {
        $script:continuePlaylist = $false
        $page = $script:playlistPage
        if ($page) { Request-Playlist @{action='list'; start=[int]$page.next; tabId=[int]$page.tabId; path=$page.path} 'Loading more tracks…' }
    }
    $PlaylistMore.Add_Click({ Load-NextPlaylistPage })
    $PlaylistItems.AddHandler([System.Windows.Controls.Button]::ClickEvent, [System.Windows.RoutedEventHandler]{
        $track = $_.OriginalSource.Tag
        $page = $script:playlistPage
        if ($track -and $page) {
            Request-Playlist @{action='play'; tabId=[int]$page.tabId; path=$page.path; index=$track.index; id=$track.id} "Starting $($track.title)…"
        }
    })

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

    function Update-Cover([string]$url) {
        if ($url -eq $script:coverKey) { return }
        $script:coverKey = $url
        $Cover.Source = $CompactCover.Source = $DiscCover.Source = $null
        $uri = $null
        if (![Uri]::TryCreate($url, [UriKind]::Absolute, [ref]$uri) -or
            $uri.Scheme -ne 'https' -or !$uri.IsDefaultPort -or $uri.UserInfo -or
            ($uri.Host -ne 'i.scdn.co' -and !$uri.Host.EndsWith('.spotifycdn.com'))) { return }

        $bitmap = [System.Windows.Media.Imaging.BitmapImage]::new()
        try {
            $bitmap.BeginInit()
            $bitmap.DecodePixelWidth = 168
            $bitmap.UriSource = $uri
            $bitmap.EndInit()
            $Cover.Source = $CompactCover.Source = $DiscCover.Source = $bitmap
        } catch {
            $Cover.Source = $CompactCover.Source = $DiscCover.Source = $null
        }
    }

    function Update-Timeline($player) {
        $length = [double]$player.duration
        $canSeek = $length -gt 0 -and $player.canSeek
        $Progress.IsEnabled = $canSeek
        $script:syncingProgress = $true
        try {
            $Progress.Maximum = [Math]::Max(1, $length)
            if ($length -le 0) {
                $Elapsed.Text = $Duration.Text = '–:–'
                $Progress.Value = 0
                return
            }
            $Duration.Text = '{0}:{1:00}' -f [Math]::Floor($length / 60), ([Math]::Floor($length) % 60)
            if (!$script:draggingProgress -and !$script:seekRequest -and $script:pendingRequest.action -ne 'seek') {
                $seconds = [Math]::Max(0, [Math]::Min($length, [double]$player.position))
                $Progress.Value = $seconds
                $Elapsed.Text = '{0}:{1:00}' -f [Math]::Floor($seconds / 60), ([Math]::Floor($seconds) % 60)
            }
        } finally {
            $script:syncingProgress = $false
        }
    }

    function Update-Player($player) {
        $script:currentPlayer = $player
        Update-PlaylistSelection
        $TrackTitle.Text = if ($player.title) { $player.title } else { 'Waiting for Spotify' }
        $TrackTitle.ToolTip = $TrackTitle.Text
        $Artist.Text = if ($player.artist) { $player.artist } elseif (!$player) { 'Play a track on Spotify Web.' } else { '' }
        $Artist.ToolTip = $null
        $label = if ($player.playing) { 'Pause' } else { 'Play' }
        $icon = if ($player.playing) { 'M0,0 H4 V14 H0 Z M8,0 H12 V14 H8 Z' } else { 'M0,0 L11,7 L0,14 Z' }
        if ($Toggle.ToolTip -ne $label) {
            $ToggleGlyph.Data = $CompactToggleGlyph.Data = [System.Windows.Media.Geometry]::Parse($icon)
            $Toggle.ToolTip = $CompactToggle.ToolTip = $label
            [System.Windows.Automation.AutomationProperties]::SetName($Toggle, $label)
            [System.Windows.Automation.AutomationProperties]::SetName($CompactToggle, $label)
        }
        $Previous.IsEnabled = [bool]$player.canPrevious
        $Next.IsEnabled = $CompactNext.IsEnabled = [bool]$player.canNext
        $Toggle.IsEnabled = $CompactToggle.IsEnabled = [bool]$player.canToggle
        Update-Timeline $player
        Update-Cover $player.cover
        $script:backdropPlaying = [bool]$player.playing
        Update-BackdropMotion
    }

    function Send-PlayerCommand([string]$command) {
        Request-Playlist @{action='control'; command=$command} ''
    }

    $seekTimer = [System.Windows.Threading.DispatcherTimer]::new()
    $seekTimer.Interval = [TimeSpan]::FromMilliseconds(250)
    $seekTimer.Add_Tick({
        $seekTimer.Stop()
        $request = $script:seekRequest
        $script:seekRequest = $null
        if ($request) {
            $Progress.ToolTip = 'Seek within this track'
            Request-Playlist $request ''
        }
    })
    $Progress.Add_ValueChanged({
        if ($script:syncingProgress -or !$Progress.IsEnabled -or !$script:currentPlayer.title) { return }
        $seconds = $Progress.Value
        $script:seekRequest = @{
            action='seek'; seconds=$seconds; title=$script:currentPlayer.title; artist=$script:currentPlayer.artist
        }
        $Elapsed.Text = '{0}:{1:00}' -f [Math]::Floor($seconds / 60), ([Math]::Floor($seconds) % 60)
        $seekTimer.Stop()
        if (!$script:draggingProgress) { $seekTimer.Start() }
    })
    $Progress.AddHandler([Windows.Controls.Primitives.Thumb]::DragStartedEvent, [Windows.Controls.Primitives.DragStartedEventHandler]{
        $script:draggingProgress = $true
        $seekTimer.Stop()
    })
    $Progress.AddHandler([Windows.Controls.Primitives.Thumb]::DragCompletedEvent, [Windows.Controls.Primitives.DragCompletedEventHandler]{
        $script:draggingProgress = $false
        if ($script:seekRequest) { $seekTimer.Start() }
    })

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
        Receive-Playlist
        if (!$script:playlistTask) {
            if ($script:continuePlaylist -and $PlaylistPanel.Visibility -eq 'Visible') { Load-NextPlaylistPage }
            else { Request-Playlist @{action='status'} '' }
        }
    })
    $window.Add_Closed({ $timer.Stop(); $seekTimer.Stop() })
    if ($StartInDiscMode) {
        $window.ShowActivated = $false
        Set-PlayerMode 'Disc'
    }
    Update-Player $null
    $timer.Start()
    [void]$window.ShowDialog()
} catch {
    [void][System.Windows.MessageBox]::Show($_.Exception.Message, 'Drownin Mini Player')
} finally {
    $reopen.Dispose()
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
