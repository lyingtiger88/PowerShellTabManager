function Show-PTMGui {
    if ($PSVersionTable.PSVersion.Major -ge 6 -and $PSVersionTable.Platform -ne 'Win32NT') {
        throw 'The PTM graphical interface is available on Windows only.'
    }
    try { Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase }
    catch { throw "WPF could not be loaded. Run PTM on Windows with WPF available. $($_.Exception.Message)" }

    [xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="PowerShell Tab Manager" Height="650" Width="1000"
        MinHeight="500" MinWidth="780" WindowStartupLocation="CenterScreen"
        Background="#171A21" Foreground="#E8EAF0">
  <Grid Margin="14">
    <Grid.ColumnDefinitions><ColumnDefinition Width="260"/><ColumnDefinition Width="14"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <TextBlock Grid.Row="0" Grid.ColumnSpan="3" Text="POWER SHELL TAB MANAGER" FontSize="20" FontWeight="SemiBold" Margin="0,0,0,14" Foreground="#65C8F0"/>
    <DockPanel Grid.Row="1" Grid.Column="0">
      <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" Margin="0,10,0,0">
        <Button x:Name="NewButton" Content="New" Width="78" Margin="0,0,6,0" Padding="6"/>
        <Button x:Name="DeleteButton" Content="Delete" Width="78" Padding="6"/>
      </StackPanel>
      <ListBox x:Name="ProfileList" Background="#222733" Foreground="#E8EAF0" BorderBrush="#394252" FontSize="14" Padding="5"/>
    </DockPanel>
    <Grid Grid.Row="1" Grid.Column="2">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <TextBox x:Name="NameBox" Grid.Row="0" Padding="8" FontSize="15" Background="#222733" Foreground="#FFFFFF" BorderBrush="#394252"/>
      <TextBox x:Name="DirectoryBox" Grid.Row="1" Margin="0,8,0,8" Padding="8" Background="#222733" Foreground="#FFFFFF" BorderBrush="#394252"/>
      <TextBox x:Name="CodeBox" Grid.Row="2" AcceptsReturn="True" AcceptsTab="True" TextWrapping="NoWrap"
               VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto"
               FontFamily="Consolas" FontSize="13" Padding="10" Background="#101319" Foreground="#D8E6F3"
               BorderBrush="#394252"/>
      <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,10,0,0">
        <Button x:Name="RunButton" Content="Run" Width="90" Margin="0,0,8,0" Padding="8"/>
        <Button x:Name="SaveButton" Content="Save" Width="90" Padding="8"/>
      </StackPanel>
    </Grid>
    <TextBlock x:Name="StatusText" Grid.Row="2" Grid.ColumnSpan="3" Margin="0,12,0,0" Foreground="#AAB4C5" Text="Ready"/>
  </Grid>
</Window>
'@
    $reader = New-Object System.Xml.XmlNodeReader $xaml
    $window = [Windows.Markup.XamlReader]::Load($reader)
    $controls = @{}
    foreach ($name in @('ProfileList','NameBox','DirectoryBox','CodeBox','NewButton','DeleteButton','RunButton','SaveButton','StatusText')) {
        $controls[$name] = $window.FindName($name)
    }
    $state = [pscustomobject]@{ SelectedId = $null }
    $refresh = {
        $controls.ProfileList.Items.Clear()
        foreach ($item in $script:PTMProfiles) { [void]$controls.ProfileList.Items.Add($item.Name) }
        if ($script:PTMProfiles.Count -gt 0) {
            $index = 0
            if ($state.SelectedId) {
                for ($i=0; $i -lt $script:PTMProfiles.Count; $i++) {
                    if ($script:PTMProfiles[$i].Id -eq $state.SelectedId) { $index = $i; break }
                }
            }
            $controls.ProfileList.SelectedIndex = $index
            $state.SelectedId = $script:PTMProfiles[$index].Id
        } else {
            $state.SelectedId = $null
            $controls.NameBox.Text = ''
            $controls.DirectoryBox.Text = ''
            $controls.CodeBox.Text = ''
        }
    }
    $loadSelected = {
        $item = $script:PTMProfiles | Where-Object { $_.Id -eq $state.SelectedId } | Select-Object -First 1
        if ($item) {
            $controls.NameBox.Text = [string]$item.Name
            $controls.DirectoryBox.Text = [string]$item.WorkingDirectory
            $controls.CodeBox.Text = [string]$item.Content
        }
    }
    $saveSelected = {
        if (-not $state.SelectedId) { return }
        $item = $script:PTMProfiles | Where-Object { $_.Id -eq $state.SelectedId } | Select-Object -First 1
        if (-not $item) { return }
        if ([string]::IsNullOrWhiteSpace($controls.NameBox.Text)) {
            [System.Windows.MessageBox]::Show('Header name cannot be empty.','PTM') | Out-Null
            return
        }
        $item.Name = $controls.NameBox.Text.Trim()
        $item.WorkingDirectory = $controls.DirectoryBox.Text.Trim()
        $item.Content = $controls.CodeBox.Text
        $item.UpdatedAt = (Get-Date).ToString('o')
        Save-PTMStore
        $controls.StatusText.Text = 'Saved.'
        & $refresh
    }
    $controls.ProfileList.Add_SelectionChanged({
        if ($controls.ProfileList.SelectedIndex -ge 0 -and $controls.ProfileList.SelectedIndex -lt $script:PTMProfiles.Count) {
            $state.SelectedId = $script:PTMProfiles[$controls.ProfileList.SelectedIndex].Id
            & $loadSelected
        }
    })
    $controls.NewButton.Add_Click({
        $item = [pscustomobject]@{ Id=[guid]::NewGuid().ToString('N'); Name='New header'; Content=''; WorkingDirectory=''; CreatedAt=(Get-Date).ToString('o'); UpdatedAt=(Get-Date).ToString('o') }
        $script:PTMProfiles += $item
        $state.SelectedId = $item.Id
        Save-PTMStore
        & $refresh
        & $loadSelected
        $controls.NameBox.Focus() | Out-Null
    })
    $controls.DeleteButton.Add_Click({
        if (-not $state.SelectedId) { return }
        $answer = [System.Windows.MessageBox]::Show('Delete the selected header?','Confirm delete',[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Warning)
        if ($answer -eq [System.Windows.MessageBoxResult]::Yes) {
            $script:PTMProfiles = @($script:PTMProfiles | Where-Object { $_.Id -ne $state.SelectedId })
            $state.SelectedId = $null
            Save-PTMStore
            & $refresh
            & $loadSelected
        }
    })
    $controls.SaveButton.Add_Click({ & $saveSelected })
    $controls.RunButton.Add_Click({
        & $saveSelected
        $item = $script:PTMProfiles | Where-Object { $_.Id -eq $state.SelectedId } | Select-Object -First 1
        if (-not $item) { return }
        if ($item.WorkingDirectory) {
            if (Test-Path -LiteralPath $item.WorkingDirectory -PathType Container) { Set-Location -LiteralPath $item.WorkingDirectory }
            else { [System.Windows.MessageBox]::Show("Working directory does not exist: $($item.WorkingDirectory)",'PTM') | Out-Null; return }
        }
        try {
            $scriptBlock = [scriptblock]::Create([string]$item.Content)
            & $scriptBlock
            $controls.StatusText.Text = 'Script completed. Check the PowerShell console for output.'
        } catch {
            $controls.StatusText.Text = "Execution error: $($_.Exception.Message)"
            [System.Windows.MessageBox]::Show($_.Exception.Message,'PTM execution error',[System.Windows.MessageBoxButton]::OK,[System.Windows.MessageBoxImage]::Error) | Out-Null
        }
    })
    & $refresh
    & $loadSelected
    [void]$window.ShowDialog()
}