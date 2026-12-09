# YASB 1.8 hides its calendar navigation and limits it to the current year.
$created = $false
$instance = [Threading.Mutex]::new($true, 'Local\Dotfiles.YasbCalendar', [ref]$created)
if (-not $created) {
    $instance.Dispose()
    return
}

Add-Type -AssemblyName PresentationFramework,System.Windows.Forms

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="YASB Calendar" Width="338" SizeToContent="Height"
        WindowStyle="None" ResizeMode="NoResize" AllowsTransparency="True"
        WindowStartupLocation="Manual" Background="Transparent" ShowInTaskbar="False"
        Topmost="True" FontFamily="JetBrainsMono NF" FontSize="14" Foreground="#a9b1d6">
    <Window.Resources>
        <SolidColorBrush x:Key="Accent" Color="#7aa2f7" />
        <SolidColorBrush x:Key="Muted" Color="#565f89" />
        <SolidColorBrush x:Key="Selected" Color="#292e42" />
        <Style TargetType="Button">
            <Setter Property="Background" Value="Transparent" />
            <Setter Property="Foreground" Value="#a9b1d6" />
            <Setter Property="Padding" Value="5,3" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Surface" Background="{TemplateBinding Background}"
                                CornerRadius="4" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Surface" Property="Background" Value="{StaticResource Selected}" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>
    <Border Background="#16161e" BorderBrush="#292e42" BorderThickness="1" CornerRadius="8" Padding="10">
        <StackPanel>
            <DockPanel Margin="0,0,0,6">
                <Button x:Name="PrevYear" Content="&#x00AB;" Tag="-12" ToolTip="Previous year" />
                <Button x:Name="PrevMonth" Content="&#x2039;" Tag="-1" ToolTip="Previous month" />
                <Button x:Name="NextYear" DockPanel.Dock="Right" Content="&#x00BB;" Tag="12" ToolTip="Next year" />
                <Button x:Name="NextMonth" DockPanel.Dock="Right" Content="&#x203A;" Tag="1" ToolTip="Next month" />
                <TextBlock x:Name="MonthTitle" HorizontalAlignment="Center" VerticalAlignment="Center"
                           Foreground="{StaticResource Accent}" FontWeight="Bold" />
            </DockPanel>
            <UniformGrid x:Name="Days" Columns="8" />
            <DockPanel Margin="0,6,0,0">
                <Button x:Name="Close" DockPanel.Dock="Right" Content="&#x00D7;" ToolTip="Close calendar" />
                <Button x:Name="Today" DockPanel.Dock="Right" Content="Today" Foreground="{StaticResource Accent}" />
                <TextBlock x:Name="SelectedDate" VerticalAlignment="Center" FontSize="12" />
            </DockPanel>
        </StackPanel>
    </Border>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load([System.Xml.XmlNodeReader]::new($xaml))
$days = $window.FindName('Days')
$monthTitle = $window.FindName('MonthTitle')
$selectedDate = $window.FindName('SelectedDate')
$today = [DateTime]::Today
$state = @{ Month = $today.AddDays(1 - $today.Day); Selected = $today }

function Add-Header([string]$Text) {
    $label = [Windows.Controls.TextBlock]::new()
    $label.Text = $Text
    $label.FontSize = 12
    $label.TextAlignment = 'Center'
    $label.VerticalAlignment = 'Center'
    $label.Foreground = $window.Resources['Muted']
    [void]$days.Children.Add($label)
}

function Show-Month {
    $monthTitle.Text = $state.Month.ToString('MMMM yyyy')
    $selectedDate.Text = $state.Selected.ToString('dddd, d MMM yyyy')
    $days.Children.Clear()
    foreach ($label in 'Wk','Mo','Tu','We','Th','Fr','Sa','Su') { Add-Header $label }

    $first = $state.Month.AddDays(-(([int]$state.Month.DayOfWeek + 6) % 7))
    for ($week = 0; $week -lt 6; $week++) {
        $thursday = $first.AddDays($week * 7 + 3)
        Add-Header (1 + [Math]::Floor(($thursday.DayOfYear - 1) / 7))
        for ($col = 0; $col -lt 7; $col++) {
            $date = $first.AddDays($week * 7 + $col)
            $button = [Windows.Controls.Button]::new()
            $button.Content = [string]$date.Day
            $button.Tag = $date
            if ($date.Month -ne $state.Month.Month) { $button.Foreground = $window.Resources['Muted'] }
            if ($date -eq $today) { $button.Foreground = $window.Resources['Accent']; $button.FontWeight = 'Bold' }
            if ($date -eq $state.Selected) { $button.Background = $window.Resources['Selected'] }
            $button.Add_Click({
                $state.Selected = $this.Tag
                $state.Month = $this.Tag.AddDays(1 - $this.Tag.Day)
                Show-Month
            })
            [void]$days.Children.Add($button)
        }
    }
}

function Move-Month([int]$Amount) {
    $state.Month = $state.Month.AddMonths($Amount)
    Show-Month
}

foreach ($name in 'PrevYear','PrevMonth','NextMonth','NextYear') {
    $window.FindName($name).Add_Click({ Move-Month ([int]$this.Tag) })
}
$window.FindName('Today').Add_Click({
    $state.Selected = $today
    $state.Month = $today.AddDays(1 - $today.Day)
    Show-Month
})
$window.Add_PreviewKeyDown({
    switch ($_.Key) {
        'Escape' { $window.Close() }
        'PageUp' { Move-Month -1; $_.Handled = $true }
        'PageDown' { Move-Month 1; $_.Handled = $true }
    }
})
$window.FindName('Close').Add_Click({ $window.Close() })
$window.Add_ContentRendered({ [void]$window.Activate() })

# Center below the clock on the monitor that received the click.
$area = [Windows.Forms.Screen]::FromPoint([Windows.Forms.Cursor]::Position).WorkingArea
$window.Left = $area.Left + ($area.Width - $window.Width) / 2
$window.Top = $area.Top + 4
Show-Month
try {
    [void]$window.ShowDialog()
} finally {
    $instance.ReleaseMutex()
    $instance.Dispose()
}
