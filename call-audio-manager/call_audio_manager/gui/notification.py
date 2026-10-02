import subprocess
from call_audio_manager.backend.logger import get_logger

logger = get_logger()

def send_notification(title: str, message: str, icon: str = "audio-headset") -> None:
    """Send desktop notification via notify-send or KDE KNotification fallback."""
    try:
        subprocess.run(["notify-send", "-i", icon, "-a", "Call Audio Manager", title, message], check=False)
    except Exception as e:
        logger.warning(f"Could not send desktop notification: {e}")
