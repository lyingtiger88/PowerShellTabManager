using System.Windows;
using System.Windows.Controls;
using PTM.Models;
namespace PTM;
public sealed class EditProfileDialog:Window{
 readonly Profile value;
 readonly TextBox name=new(){Margin=new Thickness(0,4,0,10),Padding=new Thickness(7)};
 readonly TextBox dir=new(){Margin=new Thickness(0,4,0,10),Padding=new Thickness(7)};
 readonly TextBox body=new(){AcceptsReturn=true,AcceptsTab=true,VerticalScrollBarVisibility=ScrollBarVisibility.Auto,FontFamily=new System.Windows.Media.FontFamily("Consolas"),FontSize=13};
 readonly Slider cardWidth; readonly Slider cardHeight;
 EditProfileDialog(Profile p){
  value=p;Title="Edit header";Width=680;Height=590;WindowStartupLocation=WindowStartupLocation.CenterOwner;
  var root=new DockPanel{Margin=new Thickness(14)};
  var buttons=new StackPanel{Orientation=Orientation.Horizontal,HorizontalAlignment=HorizontalAlignment.Right};
  var ok=new Button{Content="Save",Width=85,Margin=new Thickness(4),IsDefault=true};
  var cancel=new Button{Content="Cancel",Width=85,Margin=new Thickness(4),IsCancel=true};
  ok.Click+=(_,_)=>{value.Name=name.Text.Trim();value.Content=body.Text;value.WorkingDirectory=dir.Text;value.CardWidth=cardWidth.Value;value.CardHeight=cardHeight.Value;value.UpdatedAt=DateTime.Now;DialogResult=true;};
  buttons.Children.Add(ok);buttons.Children.Add(cancel);DockPanel.SetDock(buttons,Dock.Bottom);root.Children.Add(buttons);
  var fields=new DockPanel();var top=new StackPanel();
  top.Children.Add(new TextBlock{Text="Header name"});name.Text=p.Name;top.Children.Add(name);
  top.Children.Add(new TextBlock{Text="Working directory (optional)"});dir.Text=p.WorkingDirectory??"";top.Children.Add(dir);
  top.Children.Add(new TextBlock{Text="This header card width"});cardWidth=new Slider{Minimum=120,Maximum=420,Value=p.CardWidth??230};top.Children.Add(cardWidth);
  top.Children.Add(new TextBlock{Text="This header card height"});cardHeight=new Slider{Minimum=54,Maximum=180,Value=p.CardHeight??76};top.Children.Add(cardHeight);
  top.Children.Add(new TextBlock{Text="PowerShell content"});DockPanel.SetDock(top,Dock.Top);fields.Children.Add(top);
  body.Text=p.Content;fields.Children.Add(body);root.Children.Add(fields);Content=root;
 }
 public static Profile? Edit(Window owner,Profile p){
  var copy=new Profile{Id=p.Id,Name=p.Name,Content=p.Content,WorkingDirectory=p.WorkingDirectory,CardWidth=p.CardWidth,CardHeight=p.CardHeight};
  var d=new EditProfileDialog(copy){Owner=owner};return d.ShowDialog()==true?copy:null;
 }
}