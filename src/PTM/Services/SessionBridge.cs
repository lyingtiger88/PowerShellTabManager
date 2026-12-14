using System.Text.Json;
namespace PTM.Services;
public sealed class SessionBridge {
 readonly string root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"PTM");
 string Sessions=>Path.Combine(root,"sessions"); string Queue=>Path.Combine(root,"queue");
 public sealed record SessionInfo(string Id,string Host,string Elevated,string CurrentDirectory);
 public SessionBridge(){Directory.CreateDirectory(Sessions);Directory.CreateDirectory(Queue);}
 public List<SessionInfo> GetSessions(){var list=new List<SessionInfo>();foreach(var f in Directory.EnumerateFiles(Sessions,"*.json"))try{var s=JsonSerializer.Deserialize<SessionInfo>(File.ReadAllText(f));if(s!=null)list.Add(s);}catch{}return list;}
 public void Send(string sessionId,string content,string action){var sessionQueue=Path.Combine(Queue,sessionId);Directory.CreateDirectory(sessionQueue);var id=Guid.NewGuid().ToString("N");var script=Path.Combine(sessionQueue,id+".ps1");File.WriteAllText(script,content,new System.Text.UTF8Encoding(true));File.WriteAllText(Path.Combine(sessionQueue,id+".json"),JsonSerializer.Serialize(new{Id=id,Script=script,Action=action}));}
}