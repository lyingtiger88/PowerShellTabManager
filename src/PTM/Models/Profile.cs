namespace PTM.Models;
public sealed class Profile {
 public string Id {get;set;} = Guid.NewGuid().ToString("N");
 public string Name {get;set;} = "New header";
 public string Content {get;set;} = "";
 public string? WorkingDirectory {get;set;}
 public double? CardWidth {get;set;}
 public double? CardHeight {get;set;}
 public DateTime UpdatedAt {get;set;} = DateTime.Now;
}
public sealed class PtMSettings {
 public double SidebarWidth {get;set;} = 280;
 public double CardWidth {get;set;} = 230;
 public double CardHeight {get;set;} = 76;
}