# Call Audio Manager

**Call Audio Manager** is a GUI and CLI tool designed for **Arch Linux with KDE Plasma, PipeWire, and WirePlumber**. It provides temporary, on-demand audio routing for phone calls (e.g. Motorola Edge 30 Fusion via Bluetooth) with optional application audio sharing (e.g., Firefox, Spotify, mpv, VLC) while keeping existing default audio configurations completely intact.

---

## 1. Routing Architecture

### Signal Topology
```
[ Selected Applications (Firefox, etc.) ] ───┐
                                              ├──> [ Call_Mix ] ───> [ Motorola Phone Input (Stream/Input/Audio) ]
[ AW725H Microphone (Audio/Source) ] ─────────┘

[ Selected Applications ] ──────────────────────────────────────────> [ AW725H Headphones (Audio/Sink) ]

[ Motorola Phone Output (Stream/Output/Audio) ] ────────────────────> [ AW725H Headphones (Audio/Sink) ]
```

### Key Technical Mechanisms
1. **Dynamic Node Identification**: Uses stable metadata (`node.name`, `node.description`, `media.class`, `application.name`, `application.process.binary`, `device.name`) rather than unstable numeric IDs.
2. **Virtual Mixer (`Call_Mix`)**: Loads a temporary null sink (`pactl load-module module-null-sink sink_name=Call_Mix`) to cleanly mix microphone audio and selected application audio before sending to the phone's input stream (`bluez_output...`).
3. **Feedback Loop Protection**: Constructs a directed audio flow graph prior to link creation. Performs cycle detection from phone output (`bluez_input...`) to phone input (`bluez_output...`). Rejects any connection that would route incoming phone audio back into the phone input.
4. **Dynamic Application Stream Re-linking**: Uses a background thread watcher to monitor PipeWire stream creation. If a target application (e.g. Firefox) pauses/restarts video playback or creates a new stream, it automatically re-links the output ports to `Call_Mix`.
5. **Temporary & Clean State Management**: Tracks all created links and modules in `$XDG_RUNTIME_DIR/call-audio-manager/state.json`. When stopped or cleaned up, it cleanly removes only its own created objects without touching global WirePlumber or PipeWire configuration.

---

## 2. Directory Structure

```
call-audio-manager/
├── call_audio_manager/
│   ├── __init__.py
│   ├── main.py                  # Primary entry point (CLI/GUI router)
│   ├── backend/
│   │   ├── __init__.py
│   │   ├── config.py            # State persistence ($XDG_RUNTIME_DIR/call-audio-manager/state.json)
│   │   ├── logger.py            # Rotating logger (~/.local/state/call-audio-manager/app.log)
│   │   ├── pipewire.py          # PipeWire dump parser & pw-link executor
│   │   ├── routing.py           # Core RoutingController orchestrator
│   │   ├── safety.py            # Feedback loop validator
│   │   └── watcher.py           # Background dynamic stream watcher
│   ├── cli/
│   │   ├── __init__.py
│   │   └── commands.py          # Command line interface commands
│   └── gui/
│       ├── __init__.py
│       ├── app.py               # PySide6 Qt main window
│       ├── notification.py      # KDE desktop notifications wrapper
│       └── tray.py              # KDE System tray integration
├── packaging/
│   ├── call-audio-manager.desktop
│   └── PKGBUILD                 # Arch Linux package specification
├── install.sh                   # Local installer / uninstaller script
└── README.md
```

---

## 3. Installation & Requirements

### Arch Linux Dependencies
```bash
sudo pacman -S pipewire wireplumber pipewire-pulse python python-pyside6 libnotify
```

### Installation
To install for the current user (`~/.local/bin/call-audio-manager` and `~/.local/share/applications/call-audio-manager.desktop`):
```bash
./install.sh
```

### Arch PKGBUILD Build
```bash
cd packaging
makepkg -si
```

---

## 4. Command Line Usage

| Command | Description |
| :--- | :--- |
| `call-audio-manager status` | Show current routing status, connected phone devices, and active links |
| `call-audio-manager list-devices` | List physical audio sinks, sources, and Bluetooth phone streams |
| `call-audio-manager list-streams` | List active application audio streams |
| `call-audio-manager start` | Start call audio routing (creates virtual mixer and links) |
| `call-audio-manager start --dry-run` | Dry-run simulation (prints exact commands without executing) |
| `call-audio-manager stop` | Stop routing and cleanly restore original PipeWire state |
| `call-audio-manager cleanup` | Emergency crash recovery: remove orphan null-sinks and links |
| `call-audio-manager add-app <name>` | Add application (e.g. `firefox`, `spotify`, `vlc`) to call mix |
| `call-audio-manager remove-app <name>` | Remove application from call mix |
| `call-audio-manager graph` | Display text representation of audio graph |
| `call-audio-manager diagnostics` | Dump full PipeWire diagnostics (`wpctl status`, `pw-link -l`, node dump) |

---

## 5. GUI Features

Launching `call-audio-manager` without arguments opens the PySide6 Qt GUI:
- **My Listening Device**: Dropdown to select active headphones (defaults to AW725H).
- **My Microphone**: Dropdown to select active microphone (defaults to AW725H mic).
- **Phone Connection**: Live badge displaying phone connection status.
- **Share Application Audio**: Checkbox list of active audio streams (Firefox, Spotify, mpv, etc.) + custom app entry.
- **Call Routing Controls**: Large toggle button ("Start Call Routing" / "Stop Call Routing") + status indicators for Mic->Phone, App->Phone, Phone->Headset, and Feedback Protection.
- **Volume & Gain Controls**: Independent sliders for Microphone, Application contribution, and Phone incoming audio.
- **Diagnostics & Graph**: Embedded live graph viewer and system diagnostics with a "Copy Diagnostics" button.
- **KDE Plasma Integration**: System tray icon with quick actions and KDE desktop notifications.

---

## 6. Uninstallation

```bash
./install.sh --uninstall
```

---

## 7. Crash Recovery & Diagnostics

If the program crashes or the system resumes from suspend, run:
```bash
call-audio-manager cleanup
```
This inspects `$XDG_RUNTIME_DIR/call-audio-manager/state.json` and system modules, unloads orphan `Call_Mix` null sinks, removes temporary links, and resets state cleanly.

Logs are written to:
`~/.local/state/call-audio-manager/app.log` (rotating, max 2MB).
