using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using PTM.Models;
using PTM.Services;
namespace PTM;
public partial class MainWindow : Window {
 readonly ProfileStore store=new(); readonly SessionBridge bridge=new();
 readonly List<Profile> data; readonly PtMSettings settings;
 UIElement? fullSidebar; bool hidden;
 Profile? Selected=>Profiles.SelectedItem as Profile;
 public MainWindow(){InitializeComponent();data=store.LoadProfiles();settings=store.LoadSettings();SideCol.Width=new GridLength(settings.SidebarWidth);fullSidebar=SidePanel.Child;RefreshProfiles();RefreshSessions();PreviewKeyDown+=OnKeyDown;}
 void RefreshProfiles(){var q=Search?.Text?.Trim()??"";Profiles.ItemsSource=null;foreach(var p in data){p.CardWidth??=settings.CardWidth;p.CardHeight??=settings.CardHeight;}Profiles.ItemsSource=data.Where(p=>p.Name.Contains(q,StringComparison.OrdinalIgnoreCase)).ToList();}
 void RefreshSessions(){var s=bridge.GetSessions();Sessions.ItemsSource=s;if(s.Count>0)Sessions.SelectedIndex=0;Status.Text=s.Count==0?"No session registered. Import PTM.psm1 in the target shell.":$"{s.Count} PowerShell session(s) detected.";}
 void Save(){settings.SidebarWidth=hidden?settings.SidebarWidth:SideCol.ActualWidth;store.Save(data,settings);}
 void Search_Changed(object sender,TextChangedEventArgs e)=>RefreshProfiles();
 void New_Click(object sender,RoutedEventArgs e){var p=EditProfileDialog.Edit(this,new Profile());if(p==null)return;data.Add(p);RefreshProfiles();Profiles.SelectedItem=data.FirstOrDefault(x=>x.Id==p.Id);Save();}
 void Edit_Click(object sender,RoutedEventArgs e){if((sender as FrameworkElement)?.Tag is not string id)return;var p=data.FirstOrDefault(x=>x.Id==id);if(p==null)return;var edited=EditProfileDialog.Edit(this,p);if(edited==null)return;p.Name=edited.Name;p.Content=edited.Content;p.WorkingDirectory=edited.WorkingDirectory;p.UpdatedAt=DateTime.Now;RefreshProfiles();Save();}
 void Delete_Click(object sender,RoutedEventArgs e){if((sender as FrameworkElement)?.Tag is not string id)return;var p=data.FirstOrDefault(x=>x.Id==id);if(p==null||MessageBox.Show($"Delete {p.Name}?","PTM",MessageBoxButton.YesNo)!=MessageBoxResult.Yes)return;data.Remove(p);RefreshProfiles();Save();}
 void Load_Click(object sender,RoutedEventArgs e)=>Send("Load"); void Run_Click(object sender,RoutedEventArgs e)=>Send("Run");
 void Send(string action){if(Selected==null){MessageBox.Show("Select a header first.");return;}if(Sessions.SelectedItem is not SessionBridge.SessionInfo s){MessageBox.Show("No registered PowerShell session. Import PTM.psm1 in that session.");return;}try{bridge.Send(s.Id,Selected.Content,action);Status.Text=$"{action} queued for {s.Host}; it will be handled at the next prompt.";}catch(Exception ex){MessageBox.Show(ex.Message,"PTM");}}
 void Hide_Click(object sender,RoutedEventArgs e)=>TogglePanel();
 void OnKeyDown(object sender,KeyEventArgs e){if(Keyboard.Modifiers==(ModifierKeys.Control|ModifierKeys.Shift)&&e.Key==Key.Space){TogglePanel();e.Handled=true;}}
 void TogglePanel(){if(!hidden){fullSidebar=SidePanel.Child;SidePanel.Child=new Button{Content="PTM  ›",Foreground=System.Windows.Media.Brushes.White,Background=new System.Windows.Media.SolidColorBrush(System.Windows.Media.Color.FromRgb(34,41,54)),BorderThickness=new Thickness(0),Click=(_,_)=>TogglePanel()};SideCol.Width=new GridLength(42);hidden=true;}else{SidePanel.Child=fullSidebar;SideCol.Width=new GridLength(settings.SidebarWidth);hidden=false;}}
 void Splitter_Done(object sender,System.Windows.Controls.Primitives.DragCompletedEventArgs e)=>Save();
 void Layout_Click(object sender,RoutedEventArgs e){var d=new LayoutDialog(settings){Owner=this};if(d.ShowDialog()!=true)return;settings.SidebarWidth=d.SidebarWidth;settings.CardWidth=d.CardWidth;settings.CardHeight=d.CardHeight;foreach(var p in data){p.CardWidth=settings.CardWidth;p.CardHeight=settings.CardHeight;}if(!hidden)SideCol.Width=new GridLength(settings.SidebarWidth);RefreshProfiles();Save();}
}
