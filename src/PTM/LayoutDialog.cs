using System.Windows;
using System.Windows.Controls;
using PTM.Models;
namespace PTM;
public sealed class LayoutDialog:Window{
 public double SidebarWidth{get;private set;} public double CardWidth{get;private set;} public double CardHeight{get;private set;}
 public LayoutDialog(PtMSettings s){Title="PTM layout";Width=370;Height=300;WindowStartupLocation=WindowStartupLocation.CenterOwner;var root=new StackPanel{Margin=new Thickness(18)};var a=Add(root,"Sidebar width",180,520,s.SidebarWidth);var b=Add(root,"Header width",120,420,s.CardWidth);var c=Add(root,"Header height",54,180,s.CardHeight);var ok=new Button{Content="Apply",Margin=new Thickness(0,18,0,0),IsDefault=true,Padding=new Thickness(8)};ok.Click+=(_,_)=>{SidebarWidth=a.Value;CardWidth=b.Value;CardHeight=c.Value;DialogResult=true;};root.Children.Add(ok);Content=root;}
 static Slider Add(Panel p,string label,double min,double max,double value){p.Children.Add(new TextBlock{Text=label,Margin=new Thickness(0,9,0,2)});var s=new Slider{Minimum=min,Maximum=max,Value=value};p.Children.Add(s);return s;}
}
