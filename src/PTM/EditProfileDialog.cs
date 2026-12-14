using System.Windows;
using System.Windows.Controls;
using PTM.Models;

namespace PTM;

public sealed class EditProfileDialog : Window
{
    private readonly TextBox name = new() { Margin = new Thickness(0, 4, 0, 10), Padding = new Thickness(7) };
    private readonly TextBox directory = new() { Margin = new Thickness(0, 4, 0, 10), Padding = new Thickness(7) };
    private readonly TextBox body = new()
    {
        AcceptsReturn = true,
        AcceptsTab = true,
        VerticalScrollBarVisibility = ScrollBarVisibility.Auto,
        FontFamily = new System.Windows.Media.FontFamily("Consolas"),
        FontSize = 13
    };
    private readonly Slider cardWidth;
    private readonly Slider cardHeight;

    private EditProfileDialog(Profile profile)
    {
        Title = "Edit header";
        Width = 680;
        Height = 590;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;

        var root = new DockPanel { Margin = new Thickness(14) };
        var buttons = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            HorizontalAlignment = HorizontalAlignment.Right
        };

        var ok = new Button { Content = "Save", Width = 85, Margin = new Thickness(4), IsDefault = true };
        var cancel = new Button { Content = "Cancel", Width = 85, Margin = new Thickness(4), IsCancel = true };

        ok.Click += (_, _) =>
        {
            var headerName = name.Text?.Trim() ?? string.Empty;
            if (string.IsNullOrWhiteSpace(headerName))
            {
                MessageBox.Show(this, "Header name cannot be empty.", "PTM",
                    MessageBoxButton.OK, MessageBoxImage.Information);
                name.Focus();
                return;
            }

            profile.Name = headerName;
            profile.Content = body.Text ?? string.Empty;
            profile.WorkingDirectory = string.IsNullOrWhiteSpace(directory.Text) ? null : directory.Text.Trim();
            profile.CardWidth = cardWidth.Value;
            profile.CardHeight = cardHeight.Value;
            profile.UpdatedAt = DateTime.Now;
            DialogResult = true;
        };

        buttons.Children.Add(ok);
        buttons.Children.Add(cancel);
        DockPanel.SetDock(buttons, Dock.Bottom);
        root.Children.Add(buttons);

        var fields = new DockPanel();
        var top = new StackPanel();

        top.Children.Add(new TextBlock { Text = "Header name" });
        name.Text = profile.Name;
        top.Children.Add(name);

        top.Children.Add(new TextBlock { Text = "Working directory (optional)" });
        directory.Text = profile.WorkingDirectory ?? string.Empty;
        top.Children.Add(directory);

        top.Children.Add(new TextBlock { Text = "This header card width" });
        cardWidth = new Slider { Minimum = 120, Maximum = 420, Value = profile.CardWidth ?? 230 };
        top.Children.Add(cardWidth);

        top.Children.Add(new TextBlock { Text = "This header card height" });
        cardHeight = new Slider { Minimum = 54, Maximum = 180, Value = profile.CardHeight ?? 76 };
        top.Children.Add(cardHeight);

        top.Children.Add(new TextBlock { Text = "PowerShell content" });
        DockPanel.SetDock(top, Dock.Top);
        fields.Children.Add(top);

        body.Text = profile.Content;
        fields.Children.Add(body);
        root.Children.Add(fields);
        Content = root;
    }

    public static Profile? Edit(Window owner, Profile profile)
    {
        var copy = new Profile
        {
            Id = profile.Id,
            Name = profile.Name,
            Content = profile.Content,
            WorkingDirectory = profile.WorkingDirectory,
            CardWidth = profile.CardWidth,
            CardHeight = profile.CardHeight
        };

        var dialog = new EditProfileDialog(copy) { Owner = owner };
        return dialog.ShowDialog() == true ? copy : null;
    }
}
