using System.Text.Json;
using PTM.Models;
namespace PTM.Services;
public sealed class ProfileStore {
 readonly string root = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"PTM");
 readonly JsonSerializerOptions options = new(){WriteIndented=true};
 string Profiles => Path.Combine(root,"profiles.json");
 string Settings => Path.Combine(root,"settings.json");
 public ProfileStore(){Directory.CreateDirectory(root);}
 public List<Profile> LoadProfiles(){try{return File.Exists(Profiles)?JsonSerializer.Deserialize<List<Profile>>(File.ReadAllText(Profiles))??[]:[];}catch{return [];}}
 public PtMSettings LoadSettings(){try{return File.Exists(Settings)?JsonSerializer.Deserialize<PtMSettings>(File.ReadAllText(Settings))??new():new();}catch{return new();}}
 public void Save(List<Profile> profiles, PtMSettings settings){Write(Profiles,JsonSerializer.Serialize(profiles,options));Write(Settings,JsonSerializer.Serialize(settings,options));}
 void Write(string path,string value){var tmp=path+".tmp";if(File.Exists(path))File.Copy(path,path+".bak",true);File.WriteAllText(tmp,value);File.Move(tmp,path,true);}
}