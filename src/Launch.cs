using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Text;
using System.Windows.Forms;

[assembly: AssemblyTitle("Drownin Mini Player")]
[assembly: AssemblyProduct("Drownin Mini Player")]
[assembly: AssemblyVersion("1.2.3.0")]
[assembly: AssemblyFileVersion("1.2.3.0")]

internal static class Launch
{
    [STAThread]
    private static void Main(string[] args)
    {
        try
        {
            using (var script = Assembly.GetExecutingAssembly().GetManifestResourceStream("MiniLecteur.ps1"))
            using (var payload = new MemoryStream())
            {
                using (var gzip = new GZipStream(payload, CompressionMode.Compress, true))
                    script.CopyTo(gzip);

                var startInDiscMode = Array.Exists(args, arg => StringComparer.OrdinalIgnoreCase.Equals(arg, "--disc"));
                var command = "[void][Reflection.Assembly]::LoadFrom($env:DROWNIN_EXECUTABLE); " +
                    "$data=[IO.MemoryStream]::new([Convert]::FromBase64String([Console]::ReadLine())); " +
                    "$gzip=[IO.Compression.GZipStream]::new($data,[IO.Compression.CompressionMode]::Decompress); " +
                    "$reader=[IO.StreamReader]::new($gzip); " +
                    "try { & ([scriptblock]::Create($reader.ReadToEnd()))" +
                    (startInDiscMode ? " -StartInDiscMode" : "") + " } finally { $reader.Dispose() }";
                var encoded = Convert.ToBase64String(Encoding.Unicode.GetBytes(command));
                var powershell = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
                var start = new ProcessStartInfo(powershell, "-NoProfile -STA -EncodedCommand " + encoded)
                {
                    UseShellExecute = false,
                    CreateNoWindow = true,
                    RedirectStandardInput = true
                };
                start.EnvironmentVariables["DROWNIN_EXECUTABLE"] = Assembly.GetExecutingAssembly().Location;
                using (var process = Process.Start(start))
                {
                    process.StandardInput.WriteLine(Convert.ToBase64String(payload.ToArray()));
                    process.StandardInput.Close();
                }
            }
        }
        catch (Exception error)
        {
            MessageBox.Show(error.Message, "Drownin");
        }
    }
}
