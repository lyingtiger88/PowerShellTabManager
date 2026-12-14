using System.IO;
using System.Text;
using System.Text.Json;
using PTM.Models;

namespace PTM.Services;

public sealed class ProfileStore
{
    private readonly string root = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PTM");
    private readonly JsonSerializerOptions options = new() { WriteIndented = true };

    private string Profiles => Path.Combine(root, "profiles.json");
    private string Settings => Path.Combine(root, "settings.json");

    public ProfileStore() => Directory.CreateDirectory(root);

    public List<Profile> LoadProfiles()
    {
        try
        {
            return File.Exists(Profiles)
                ? JsonSerializer.Deserialize<List<Profile>>(File.ReadAllText(Profiles)) ?? []
                : [];
        }
        catch (IOException) { return LoadBackup<List<Profile>>(Profiles) ?? []; }
        catch (JsonException) { return LoadBackup<List<Profile>>(Profiles) ?? []; }
    }

    public PtMSettings LoadSettings()
    {
        try
        {
            return File.Exists(Settings)
                ? JsonSerializer.Deserialize<PtMSettings>(File.ReadAllText(Settings)) ?? new()
                : LoadBackup<PtMSettings>(Settings) ?? new();
        }
        catch (IOException) { return LoadBackup<PtMSettings>(Settings) ?? new(); }
        catch (JsonException) { return LoadBackup<PtMSettings>(Settings) ?? new(); }
    }

    public void Save(List<Profile> profiles, PtMSettings settings)
    {
        Write(Profiles, JsonSerializer.Serialize(profiles, options));
        Write(Settings, JsonSerializer.Serialize(settings, options));
    }

    private T? LoadBackup<T>(string path)
    {
        var backup = path + ".bak";
        if (!File.Exists(backup))
            return default;

        try { return JsonSerializer.Deserialize<T>(File.ReadAllText(backup)); }
        catch (IOException) { return default; }
        catch (JsonException) { return default; }
    }

    private static void Write(string path, string value)
    {
        var temp = path + ".tmp";
        if (File.Exists(path))
            File.Copy(path, path + ".bak", overwrite: true);

        File.WriteAllText(temp, value, new UTF8Encoding(encoderShouldEmitUTF8Identifier: false));
        File.Move(temp, path, overwrite: true);
    }
}
