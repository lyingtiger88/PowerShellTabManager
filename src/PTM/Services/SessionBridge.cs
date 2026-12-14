using System.IO;
using System.Text;
using System.Text.Json;

namespace PTM.Services;

public sealed class SessionBridge
{
    private readonly string root = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PTM");

    private string Sessions => Path.Combine(root, "sessions");
    private string Queue => Path.Combine(root, "queue");

    public sealed record SessionInfo(string Id, string Host, string Elevated, string CurrentDirectory);

    public SessionBridge()
    {
        Directory.CreateDirectory(Sessions);
        Directory.CreateDirectory(Queue);
    }

    public List<SessionInfo> GetSessions()
    {
        var list = new List<SessionInfo>();
        foreach (var file in Directory.EnumerateFiles(Sessions, "*.json"))
        {
            try
            {
                var session = JsonSerializer.Deserialize<SessionInfo>(File.ReadAllText(file));
                if (session is not null)
                    list.Add(session);
            }
            catch (IOException) { }
            catch (JsonException) { }
        }
        return list;
    }

    public void Send(string sessionId, string content, string action)
    {
        if (string.IsNullOrWhiteSpace(sessionId) ||
            sessionId.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0)
            throw new ArgumentException("Invalid PowerShell session identifier.", nameof(sessionId));

        if (action is not ("Load" or "Run"))
            throw new ArgumentException("Unsupported PTM action.", nameof(action));

        var sessionQueue = Path.Combine(Queue, sessionId);
        Directory.CreateDirectory(sessionQueue);

        var id = Guid.NewGuid().ToString("N");
        var scriptPath = Path.Combine(sessionQueue, id + ".ps1");
        var requestPath = Path.Combine(sessionQueue, id + ".json");

        File.WriteAllText(scriptPath, content, new UTF8Encoding(encoderShouldEmitUTF8Identifier: true));
        try
        {
            var request = JsonSerializer.Serialize(new { Id = id, Script = scriptPath, Action = action });
            File.WriteAllText(requestPath, request, new UTF8Encoding(encoderShouldEmitUTF8Identifier: true));
        }
        catch
        {
            if (File.Exists(scriptPath))
                File.Delete(scriptPath);
            throw;
        }
    }
}
