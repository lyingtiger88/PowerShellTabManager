using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using PTM.Models;
using PTM.Services;

namespace PTM;

public partial class MainWindow : Window
{
    private readonly ProfileStore store = new();
    private readonly SessionBridge bridge = new();
    private readonly List<Profile> data;
    private readonly PtMSettings settings;
    private UIElement? fullSidebar;
    private Thickness originalSidebarPadding;
    private bool hidden;

    private Profile? Selected => Profiles.SelectedItem as Profile;

    public MainWindow()
    {
        InitializeComponent();
        data = store.LoadProfiles();
        settings = store.LoadSettings();
        SideCol.Width = new GridLength(settings.SidebarWidth);
        originalSidebarPadding = SidePanel.Padding;
        fullSidebar = SidePanel.Child;
        RefreshProfiles();
        RefreshSessions();
        PreviewKeyDown += OnKeyDown;
    }

    private void RefreshProfiles()
    {
        var query = Search?.Text?.Trim() ?? string.Empty;
        Profiles.ItemsSource = null;
        foreach (var profile in data)
        {
            profile.CardWidth ??= settings.CardWidth;
            profile.CardHeight ??= settings.CardHeight;
        }
        Profiles.ItemsSource = data
            .Where(profile => profile.Name.Contains(query, StringComparison.OrdinalIgnoreCase))
            .ToList();
    }

    private void RefreshSessions()
    {
        var sessions = bridge.GetSessions();
        Sessions.ItemsSource = sessions;
        if (sessions.Count > 0)
            Sessions.SelectedIndex = 0;

        Status.Text = sessions.Count == 0
            ? "No session registered. Import PTM.psm1 in the target shell."
            : $"{sessions.Count} PowerShell session(s) detected.";
    }

    private void Save()
    {
        if (!hidden)
            settings.SidebarWidth = SideCol.ActualWidth;
        store.Save(data, settings);
    }

    private void Search_Changed(object sender, TextChangedEventArgs e) => RefreshProfiles();

    private void New_Click(object sender, RoutedEventArgs e)
    {
        var profile = EditProfileDialog.Edit(this,
            new Profile { CardWidth = settings.CardWidth, CardHeight = settings.CardHeight });
        if (profile is null)
            return;

        data.Add(profile);
        RefreshProfiles();
        Profiles.SelectedItem = data.FirstOrDefault(item => item.Id == profile.Id);
        Save();
    }

    private void Edit_Click(object sender, RoutedEventArgs e)
    {
        if ((sender as FrameworkElement)?.Tag is not string id)
            return;

        var profile = data.FirstOrDefault(item => item.Id == id);
        if (profile is null)
            return;

        var edited = EditProfileDialog.Edit(this, profile);
        if (edited is null)
            return;

        profile.Name = edited.Name;
        profile.Content = edited.Content;
        profile.WorkingDirectory = edited.WorkingDirectory;
        profile.CardWidth = edited.CardWidth;
        profile.CardHeight = edited.CardHeight;
        profile.UpdatedAt = DateTime.Now;
        RefreshProfiles();
        Save();
    }

    private void Delete_Click(object sender, RoutedEventArgs e)
    {
        if ((sender as FrameworkElement)?.Tag is not string id)
            return;

        var profile = data.FirstOrDefault(item => item.Id == id);
        if (profile is null ||
            MessageBox.Show($"Delete {profile.Name}?", "PTM",
                MessageBoxButton.YesNo, MessageBoxImage.Warning) != MessageBoxResult.Yes)
            return;

        data.Remove(profile);
        RefreshProfiles();
        Save();
    }

    private void Load_Click(object sender, RoutedEventArgs e) => Send("Load");
    private void Run_Click(object sender, RoutedEventArgs e) => Send("Run");

    private void Send(string action)
    {
        if (Selected is null)
        {
            MessageBox.Show("Select a header first.");
            return;
        }

        if (Sessions.SelectedItem is not SessionBridge.SessionInfo session)
        {
            MessageBox.Show("No registered PowerShell session. Import PTM.psm1 in that session.");
            return;
        }

        try
        {
            bridge.Send(session.Id, Selected.Content, action);
            Status.Text = $"{action} queued for {session.Host}; it will be handled at the next prompt.";
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, "PTM", MessageBoxButton.OK, MessageBoxImage.Error);
        }
    }

    private void Hide_Click(object sender, RoutedEventArgs e) => TogglePanel();

    private void OnKeyDown(object sender, KeyEventArgs e)
    {
        if (Keyboard.Modifiers == (ModifierKeys.Control | ModifierKeys.Shift) && e.Key == Key.Space)
        {
            TogglePanel();
            e.Handled = true;
        }
    }

    private void TogglePanel()
    {
        if (!hidden)
        {
            fullSidebar = SidePanel.Child;
            SidePanel.Padding = new Thickness(0);
            var restoreButton = new Button
            {
                Content = "PTM ›",
                Foreground = System.Windows.Media.Brushes.White,
                Background = new System.Windows.Media.SolidColorBrush(
                    System.Windows.Media.Color.FromRgb(34, 41, 54)),
                BorderThickness = new Thickness(0)
            };
            restoreButton.Click += (_, _) => TogglePanel();
            SidePanel.Child = restoreButton;
            SideCol.Width = new GridLength(42);
            hidden = true;
        }
        else
        {
            SidePanel.Child = fullSidebar;
            SidePanel.Padding = originalSidebarPadding;
            SideCol.Width = new GridLength(settings.SidebarWidth);
            hidden = false;
        }
    }

    private void Splitter_Done(object sender,
        System.Windows.Controls.Primitives.DragCompletedEventArgs e) => Save();

    private void Layout_Click(object sender, RoutedEventArgs e)
    {
        var dialog = new LayoutDialog(settings) { Owner = this };
        if (dialog.ShowDialog() != true)
            return;

        settings.SidebarWidth = dialog.SidebarWidth;
        settings.CardWidth = dialog.CardWidth;
        settings.CardHeight = dialog.CardHeight;

        if (!hidden)
            SideCol.Width = new GridLength(settings.SidebarWidth);

        RefreshProfiles();
        Save();
    }
}
