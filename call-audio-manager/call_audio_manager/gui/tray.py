from PySide6.QtWidgets import QSystemTrayIcon, QMenu
from PySide6.QtGui import QIcon, QAction
from PySide6.QtCore import QObject, Signal
from call_audio_manager.gui.notification import send_notification

class SystemTrayManager(QObject):
    toggle_routing_signal = Signal()
    toggle_firefox_signal = Signal()
    show_window_signal = Signal()
    cleanup_signal = Signal()
    quit_signal = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)

        # Standard KDE audio headset icon or generic fallback
        icon = QIcon.fromTheme("audio-headset", QIcon.fromTheme("audio-card"))
        self.tray = QSystemTrayIcon(icon, parent)
        self.tray.setToolTip("Call Audio Manager - PipeWire Routing")

        self.menu = QMenu()

        self.action_routing = QAction("Start Call Routing", self.menu)
        self.action_routing.triggered.connect(self.toggle_routing_signal.emit)
        self.menu.addAction(self.action_routing)

        self.action_firefox = QAction("Share Firefox Audio", self.menu)
        self.action_firefox.setCheckable(True)
        self.action_firefox.triggered.connect(self.toggle_firefox_signal.emit)
        self.menu.addAction(self.action_firefox)

        self.menu.addSeparator()

        action_show = QAction("Open Call Audio Manager", self.menu)
        action_show.triggered.connect(self.show_window_signal.emit)
        self.menu.addAction(action_show)

        action_cleanup = QAction("Emergency Cleanup", self.menu)
        action_cleanup.triggered.connect(self.cleanup_signal.emit)
        self.menu.addAction(action_cleanup)

        self.menu.addSeparator()

        action_quit = QAction("Quit", self.menu)
        action_quit.triggered.connect(self.quit_signal.emit)
        self.menu.addAction(action_quit)

        self.tray.setContextMenu(self.menu)
        self.tray.activated.connect(self._on_activated)
        self.tray.show()

    def _on_activated(self, reason):
        if reason == QSystemTrayIcon.Trigger:
            self.show_window_signal.emit()

    def update_state(self, is_active: bool, is_firefox_shared: bool):
        if is_active:
            self.action_routing.setText("Stop Call Routing")
            self.tray.setToolTip("Call Audio Manager - Routing ACTIVE")
        else:
            self.action_routing.setText("Start Call Routing")
            self.tray.setToolTip("Call Audio Manager - Routing IDLE")

        self.action_firefox.setChecked(is_firefox_shared)
