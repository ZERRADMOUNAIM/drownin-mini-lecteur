# Drownin Mini Player

[![Download Drownin Mini Player for Windows (.exe)](docs/bouton-telecharger.png)](https://github.com/ZERRADMOUNAIM/drownin-mini-lecteur/releases/latest/download/Drownin-Mini-Lecteur.exe) [![Download the Brave extension (.zip)](docs/download-brave-extension.png)](https://github.com/ZERRADMOUNAIM/drownin-mini-lecteur/releases/latest/download/Drownin-Brave-Extension.zip)

Drownin is a free, always-on-top Windows mini-player for Spotify Web in Brave. It shows the cover art, track, artist, and playback progress. It is an independent project.

## A smaller player with Spotify Free

If Spotify Web asks you to upgrade to Premium when you try to shrink its built-in mini-player, Drownin gives you two smaller layouts. **Compact mode** keeps the cover art and playback controls visible. **Disc mode** turns the player into a small floating disc. Both modes work with a free Spotify account.

## Installation

1. Click **Download** at the top of this page to get `Drownin-Mini-Lecteur.exe`.
2. Download the [Brave extension and local bridge](https://github.com/ZERRADMOUNAIM/drownin-mini-lecteur/releases/latest/download/Drownin-Brave-Extension.zip) and extract the ZIP to a folder you plan to keep.
3. Open PowerShell in the extracted folder and run:

   ```powershell
   Unblock-File -LiteralPath .\Register-PlaylistHost.ps1
   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Register-PlaylistHost.ps1
   ```

4. In [Brave](https://brave.com/), open `brave://extensions` and turn on **Developer mode**. Click **Load unpacked** and select the **Brave Extension** folder from the ZIP. If **Drownin Playlist** is already installed from that folder, click **Reload** on its card.
5. Open or refresh [Spotify Web](https://open.spotify.com/) in Brave and start playing a track. Double-click `Drownin-Mini-Lecteur.exe`.

Keep the extracted folder in place after setup. The player uses the extension for Spotify's track information and playback controls.

![Five-step Brave extension setup. Extract the ZIP, register the local bridge in PowerShell, enable Developer mode, load the Brave Extension folder, then refresh Spotify Web.](docs/captures/brave-extension-setup.gif)

Use **Brave with Shields enabled** to reduce ads while listening on Spotify Web. Shields may block some ads, and Spotify may still play others. Brave handles ad blocking. [Brave Shields guide](https://support.brave.app/hc/en-us/articles/360022806212-How-do-I-use-Shields-while-browsing)

## Start in disc mode when you sign in

1. Save `Drownin-Mini-Lecteur.exe` in a folder where you plan to keep it.
2. Press **Win + R**, enter `shell:startup`, and press **Enter**.
3. In the Startup folder, right-click an empty area and choose **New > Shortcut**.
4. Enter the full path to the executable in quotes, followed by `--disc`. Replace the example path with your own.

   ```text
   "C:\Apps\Drownin-Mini-Lecteur.exe" --disc
   ```

5. Name the shortcut and click **Finish**. Drownin will open as a floating disc the next time you sign in. Click the disc to expand it.

To turn off automatic startup, remove this shortcut from the Startup folder. [Microsoft's guide to startup apps](https://support.microsoft.com/en-us/windows/experience/startup-boot/configure-startup-applications-in-windows)

## Three player modes

| Mode | Controls |
| --- | --- |
| Normal | Previous, play or pause, and next. Click the rectangle in the top-right corner to switch to compact mode. |
| Compact | Cover art, play or pause, and next. Click the cover art to go back to normal mode. |
| Disc | Click anywhere outside the player to collapse it into a disc. Click the disc to restore the last layout. |

Right-click the player for a menu to switch modes or close it.

### Browse, search, and seek

1. Open a playlist on Spotify Web in Brave, then click **Playlist** in Drownin's normal mode. The rest of the playlist loads automatically. **Load more** lets you retry when more tracks are available.
2. Type a title, an artist, or both in **Search by title or artist**, then click a result to play it in Spotify. Use **×** to clear the search.
3. Look for **NOW** beside the current track. Click **Now playing** to jump to its row when the track is in the open playlist.
4. Click the playback bar or drag its thumb to seek within the current track.

![Opening a playlist, searching by title or artist, selecting a track, and seeking on the playback bar](docs/captures/playlist-search.gif)

[See the v1.2.3 update on X](https://x.com/jghanbo/status/2138075549733998637).

### Animated demo

![Drownin above the Windows 11 taskbar. The demo switches to compact mode, collapses into a disc after a desktop click, and reopens when the disc is clicked.](docs/captures/demo-trois-modes.gif)

The silent demo shows **Python** by **L’morphine**. [Listen on Spotify](https://open.spotify.com/track/6w7iYSw27oApFy0M40WHww).

[See the launch post on X](https://x.com/jghanbo/status/2138027627890069732).

## Screenshots

Each screenshot shows the full Windows 11 demo desktop, with Drownin in the bottom-right corner just above the taskbar. You can drag the player to wherever you prefer.

### Normal mode

The background animates a blurred version of the current track's cover art while the track plays. It changes with the track, and the player uses a dark gradient while cover art is unavailable.

![Normal mode showing Python by L’morphine, with its cover art blurred behind the playback controls](docs/captures/mode-normal.png)

### Compact mode

![Compact mode with cover art, a pause button, and a next button](docs/captures/mode-compact.png)

### Disc mode

![A small floating disc you can click to reopen the player](docs/captures/mode-disque.png)

## Compatibility

Drownin was tested on Windows 11 with Spotify Web in Brave. Its extension reads and controls Spotify tabs only, so playback in YouTube or another site stays independent. The player uses your existing Spotify session.

## Build from source

On Windows, use Windows PowerShell 5.1 and the .NET Framework 4.x C# compiler. Run this command from the repository root.

```powershell
powershell.exe -NoProfile -File .\build.ps1
```

The build creates `dist\Drownin-Mini-Lecteur.exe` and `dist\Drownin-Playlist-Host.exe`. Run `Register-PlaylistHost.ps1` from the repository root, then load the `extension` folder as an unpacked Brave extension.

## Licence

The source code and the Drownin icon are available under the [MIT License](LICENSE).
