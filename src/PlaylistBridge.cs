using System;
using System.Collections.Concurrent;
using System.ComponentModel;
using System.IO;
using System.IO.Pipes;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;
using System.Threading.Tasks;

public sealed class PlaylistTrack : INotifyPropertyChanged
{
    private bool isCurrent;
    public string Title { get; private set; }
    public string Artist { get; private set; }
    public int Index { get; private set; }
    public int Number { get { return Index + 1; } }
    public string Id { get; private set; }
    public bool IsCurrent
    {
        get { return isCurrent; }
        set
        {
            if (isCurrent == value) return;
            isCurrent = value;
            var changed = PropertyChanged;
            if (changed != null) changed(this, new PropertyChangedEventArgs("IsCurrent"));
        }
    }
    public event PropertyChangedEventHandler PropertyChanged;

    public PlaylistTrack(string title, string artist, int index, string id)
    {
        Title = title;
        Artist = artist;
        Index = index;
        Id = id;
    }
}

public static class PlaylistBridge
{
    private const string PipeName = "Drownin.SpotifyPlaylist";
    private const int Limit = 512 * 1024;

    public static Task<string> Send(string request)
    {
        return Task.Run(() =>
        {
            using (var pipe = new NamedPipeClientStream(".", PipeName, PipeDirection.InOut, PipeOptions.Asynchronous))
            {
                try { pipe.Connect(1800); }
                catch (TimeoutException)
                {
                    throw new InvalidOperationException("Open Brave with the Drownin Playlist extension enabled.");
                }

                Write(pipe, Encoding.UTF8.GetBytes(request));
                var response = Task.Run(() => Read(pipe));
                if (!response.Wait(42000)) throw new TimeoutException("Spotify did not respond. Refresh the playlist and try again.");
                return Encoding.UTF8.GetString(response.Result);
            }
        });
    }

    private static void Fill(Stream stream, byte[] bytes, int offset)
    {
        while (offset < bytes.Length)
        {
            int count = stream.Read(bytes, offset, bytes.Length - offset);
            if (count == 0) throw new EndOfStreamException();
            offset += count;
        }
    }

    private static byte[] Read(Stream stream)
    {
        var header = new byte[4];
        Fill(stream, header, 0);
        int size = BitConverter.ToInt32(header, 0);
        if (size < 1 || size > Limit) throw new InvalidDataException("Invalid playlist message length.");
        var message = new byte[size];
        Fill(stream, message, 0);
        return message;
    }

    private static void Write(Stream stream, byte[] message)
    {
        if (message.Length < 1 || message.Length > Limit) throw new InvalidDataException("Invalid playlist message length.");
        stream.Write(BitConverter.GetBytes(message.Length), 0, 4);
        stream.Write(message, 0, message.Length);
        stream.Flush();
    }

#if NATIVE_HOST
    private static void Main()
    {
        var security = new PipeSecurity();
        security.AddAccessRule(new PipeAccessRule(WindowsIdentity.GetCurrent().User,
            PipeAccessRights.FullControl, AccessControlType.Allow));
        using (var input = Console.OpenStandardInput())
        using (var output = Console.OpenStandardOutput())
        using (var responses = new BlockingCollection<byte[]>(1))
        {
            Task.Run(() =>
            {
                try { while (true) responses.Add(Read(input)); }
                catch (IOException) { Environment.Exit(0); }
            });
            while (true)
            {
                using (var pipe = new NamedPipeServerStream(PipeName, PipeDirection.InOut, 1,
                    PipeTransmissionMode.Byte, PipeOptions.Asynchronous, 4096, 4096, security))
                {
                    pipe.WaitForConnection();
                    try
                    {
                        Write(output, Read(pipe));
                        byte[] reply;
                        if (!responses.TryTake(out reply, 40000)) return;
                        Write(pipe, reply);
                    }
                    catch (IOException) { }
                }
            }
        }
    }
#endif
}
