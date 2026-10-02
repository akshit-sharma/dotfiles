import sys
import os
from typing import Dict, Any, List
from PySide6.QtWidgets import (
    QApplication, QMainWindow, QWidget, QVBoxLayout, QHBoxLayout,
    QLabel, QPushButton, QComboBox, QCheckBox, QGroupBox, QSlider,
    QTabWidget, QTextEdit, QFrame, QMessageBox, QLineEdit, QSplitter
)
from PySide6.QtCore import Qt, QTimer, Signal, Slot
from PySide6.QtGui import QIcon, QFont, QPalette, QColor, QClipboard

from call_audio_manager.backend.routing import RoutingController
from call_audio_manager.backend.pipewire import PipeWireInspector, PipeWireLinker
from call_audio_manager.backend.safety import SafetyValidator, FeedbackLoopError
from call_audio_manager.backend.config import load_state, save_state
from call_audio_manager.gui.tray import SystemTrayManager
from call_audio_manager.gui.notification import send_notification
from call_audio_manager.backend.logger import get_logger

logger = get_logger()

class StatusBadge(QLabel):
    def __init__(self, text="OFF", active=False, parent=None):
        super().__init__(text, parent)
        self.setAlignment(Qt.AlignCenter)
        self.set_active(active)

    def set_active(self, active: bool, text: str = None, is_warning: bool = False):
        if text:
            self.setText(text)
        if is_warning:
            self.setStyleSheet("""
                QLabel {
                    background-color: #d9534f;
                    color: white;
                    font-weight: bold;
                    border-radius: 4px;
                    padding: 3px 8px;
                }
            """)
        elif active:
            self.setStyleSheet("""
                QLabel {
                    background-color: #27ae60;
                    color: white;
                    font-weight: bold;
                    border-radius: 4px;
                    padding: 3px 8px;
                }
            """)
        else:
            self.setStyleSheet("""
                QLabel {
                    background-color: #7f8c8d;
                    color: white;
                    font-weight: bold;
                    border-radius: 4px;
                    padding: 3px 8px;
                }
            """)

class MainWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Call Audio Manager - KDE Plasma PipeWire Router")
        self.resize(780, 680)

        self.rc = RoutingController()
        self.tray = SystemTrayManager(self)

        self.tray.toggle_routing_signal.connect(self.toggle_routing)
        self.tray.toggle_firefox_signal.connect(self.toggle_firefox)
        self.tray.show_window_signal.connect(self.show_normal)
        self.tray.cleanup_signal.connect(self.on_cleanup)
        self.tray.quit_signal.connect(QApplication.quit)

        self._init_ui()

        # Polling timer to refresh devices/status every 2 seconds
        self.refresh_timer = QTimer(self)
        self.refresh_timer.timeout.connect(self.refresh_status)
        self.refresh_timer.start(2000)

        self.refresh_status()

    def _init_ui(self):
        central = QWidget()
        self.setCentralWidget(central)
        main_layout = QVBoxLayout(central)
        main_layout.setSpacing(12)
        main_layout.setContentsMargins(16, 16, 16, 16)

        # 1. Header Bar
        header = QHBoxLayout()
        title_label = QLabel("Call Audio Manager")
        title_font = QFont()
        title_font.setPointSize(16)
        title_font.setBold(True)
        title_label.setFont(title_font)
        header.addWidget(title_label)

        header.addStretch()
        self.badge_main = StatusBadge("IDLE", False)
        header.addWidget(self.badge_main)
        main_layout.addLayout(header)

        # 2. Main Tabs (Routing Controls, Volume, Diagnostics & Graph)
        tabs = QTabWidget()
        main_layout.addWidget(tabs)

        # TAB 1: Routing & Device Controls
        tab_routing = QWidget()
        tabs.addTab(tab_routing, "Audio Routing & Devices")
        lay_routing = QVBoxLayout(tab_routing)
        lay_routing.setSpacing(12)

        # Section 1 & 2: Sinks and Sources
        grp_devices = QGroupBox("My Audio Devices")
        lay_dev = QVBoxLayout(grp_devices)

        h1 = QHBoxLayout()
        h1.addWidget(QLabel("1. Listening Device (Headphones):"))
        self.cmb_sinks = QComboBox()
        h1.addWidget(self.cmb_sinks, 1)
        lay_dev.addLayout(h1)

        h2 = QHBoxLayout()
        h2.addWidget(QLabel("2. Microphone Source:"))
        self.cmb_sources = QComboBox()
        h2.addWidget(self.cmb_sources, 1)
        lay_dev.addLayout(h2)

        lay_routing.addWidget(grp_devices)

        # Section 3: Phone Connection Status
        grp_phone = QGroupBox("Phone Connection (Bluetooth / WirePlumber)")
        lay_phone = QHBoxLayout(grp_phone)

        self.lbl_phone_in = QLabel("Incoming (From Phone): Checking...")
        self.lbl_phone_out = QLabel("Outgoing (To Phone): Checking...")
        self.badge_phone = StatusBadge("OFF", False)

        lay_phone.addWidget(self.lbl_phone_in)
        lay_phone.addWidget(self.lbl_phone_out)
        lay_phone.addStretch()
        lay_phone.addWidget(self.badge_phone)
        lay_routing.addWidget(grp_phone)

        # Section 4: Share Application Audio
        grp_apps = QGroupBox("4. Share Application Audio (Send to Phone Call Mix)")
        lay_apps = QVBoxLayout(grp_apps)

        self.lay_app_checkboxes = QVBoxLayout()
        lay_apps.addLayout(self.lay_app_checkboxes)

        h_add = QHBoxLayout()
        self.txt_custom_app = QLineEdit()
        self.txt_custom_app.setPlaceholderText("Enter app name/binary (e.g. firefox, spotify, vlc)...")
        btn_add_app = QPushButton("Add Custom App")
        btn_add_app.clicked.connect(self.on_add_custom_app)
        h_add.addWidget(self.txt_custom_app)
        h_add.addWidget(btn_add_app)
        lay_apps.addLayout(h_add)

        lay_routing.addWidget(grp_apps)

        # Section 5: Call Routing Controls & Status Indicators
        grp_ctrl = QGroupBox("5. Call Routing Controls & Status")
        lay_ctrl = QVBoxLayout(grp_ctrl)

        self.btn_toggle_routing = QPushButton("Start Call Routing")
        btn_font = QFont()
        btn_font.setPointSize(12)
        btn_font.setBold(True)
        self.btn_toggle_routing.setFont(btn_font)
        self.btn_toggle_routing.setFixedHeight(42)
        self.btn_toggle_routing.setStyleSheet("""
            QPushButton {
                background-color: #3b78e7;
                color: white;
                border-radius: 6px;
            }
            QPushButton:hover {
                background-color: #2a65d6;
            }
        """)
        self.btn_toggle_routing.clicked.connect(self.toggle_routing)
        lay_ctrl.addWidget(self.btn_toggle_routing)

        # Status indicators row
        h_ind = QHBoxLayout()
        h_ind.addWidget(QLabel("Mic -> Phone:"))
        self.ind_mic_phone = StatusBadge("OFF", False)
        h_ind.addWidget(self.ind_mic_phone)

        h_ind.addWidget(QLabel("Browser -> Phone:"))
        self.ind_app_phone = StatusBadge("OFF", False)
        h_ind.addWidget(self.ind_app_phone)

        h_ind.addWidget(QLabel("Phone -> Headset:"))
        self.ind_phone_headset = StatusBadge("OFF", False)
        h_ind.addWidget(self.ind_phone_headset)

        h_ind.addWidget(QLabel("Feedback Protection:"))
        self.ind_feedback = StatusBadge("OK", True)
        h_ind.addWidget(self.ind_feedback)

        lay_ctrl.addLayout(h_ind)
        lay_routing.addWidget(grp_ctrl)

        # TAB 2: Volume Controls
        tab_vol = QWidget()
        tabs.addTab(tab_vol, "Volume & Gain Controls")
        lay_vol = QVBoxLayout(tab_vol)

        def make_slider(name):
            grp = QGroupBox(name)
            l = QHBoxLayout(grp)
            sld = QSlider(Qt.Horizontal)
            sld.setRange(0, 100)
            sld.setValue(100)
            lbl = QLabel("100%")
            sld.valueChanged.connect(lambda v: lbl.setText(f"{v}%"))
            l.addWidget(sld, 1)
            l.addWidget(lbl)
            lay_vol.addWidget(grp)
            return sld

        self.sld_mic = make_slider("Microphone Contribution")
        self.sld_mic.setValue(100)
        self.sld_mic.valueChanged.connect(self.on_volume_change)

        self.sld_app = make_slider("Browser / Application Contribution")
        self.sld_app.setValue(60)
        self.sld_app.valueChanged.connect(self.on_volume_change)

        self.sld_phone = make_slider("Phone Incoming Audio")
        self.sld_phone.setValue(100)
        self.sld_phone.valueChanged.connect(self.on_volume_change)

        lay_vol.addStretch()

        # TAB 3: Graph & Diagnostics
        tab_diag = QWidget()
        tabs.addTab(tab_diag, "Graph & Diagnostics")
        lay_diag = QVBoxLayout(tab_diag)

        self.txt_graph = QTextEdit()
        self.txt_graph.setReadOnly(True)
        self.txt_graph.setFont(QFont("Monospace", 9))
        lay_diag.addWidget(QLabel("Audio Topology Graph:"))
        lay_diag.addWidget(self.txt_graph)

        self.txt_diag = QTextEdit()
        self.txt_diag.setReadOnly(True)
        self.txt_diag.setFont(QFont("Monospace", 9))
        lay_diag.addWidget(QLabel("PipeWire System Diagnostics:"))
        lay_diag.addWidget(self.txt_diag)

        h_diag_btns = QHBoxLayout()
        btn_copy = QPushButton("Copy Diagnostics")
        btn_copy.clicked.connect(self.on_copy_diagnostics)
        btn_refresh = QPushButton("Refresh Diagnostics")
        btn_refresh.clicked.connect(self.refresh_diagnostics)
        h_diag_btns.addWidget(btn_copy)
        h_diag_btns.addWidget(btn_refresh)
        lay_diag.addLayout(h_diag_btns)

        # Footer Actions
        footer = QHBoxLayout()
        self.chk_dry_run = QCheckBox("Dry-Run Mode (Simulate without PipeWire changes)")
        footer.addWidget(self.chk_dry_run)
        footer.addStretch()

        btn_cleanup = QPushButton("Reset / Cleanup Audio Routing")
        btn_cleanup.clicked.connect(self.on_cleanup)
        footer.addWidget(btn_cleanup)

        main_layout.addLayout(footer)

    def refresh_status(self):
        status = self.rc.get_status()
        is_active = status["active"]

        # Update main badge
        if is_active:
            self.badge_main.set_active(True, "ROUTING ACTIVE")
            self.btn_toggle_routing.setText("Stop Call Routing")
            self.btn_toggle_routing.setStyleSheet("""
                QPushButton {
                    background-color: #d9534f;
                    color: white;
                    border-radius: 6px;
                }
                QPushButton:hover {
                    background-color: #c9302c;
                }
            """)
        else:
            self.badge_main.set_active(False, "IDLE")
            self.btn_toggle_routing.setText("Start Call Routing")
            self.btn_toggle_routing.setStyleSheet("""
                QPushButton {
                    background-color: #3b78e7;
                    color: white;
                    border-radius: 6px;
                }
                QPushButton:hover {
                    background-color: #2a65d6;
                }
            """)

        # Refresh Sinks ComboBox
        self.cmb_sinks.blockSignals(True)
        self.cmb_sinks.clear()
        for s in status["sinks"]:
            self.cmb_sinks.addItem(f"{s['description']} ({s['name']})", s["name"])
        self.cmb_sinks.blockSignals(False)

        # Refresh Sources ComboBox
        self.cmb_sources.blockSignals(True)
        self.cmb_sources.clear()
        for s in status["sources"]:
            self.cmb_sources.addItem(f"{s['description']} ({s['name']})", s["name"])
        self.cmb_sources.blockSignals(False)

        # Phone connection info
        p_in = status["phone_in"]
        p_out = status["phone_out"]
        if p_in and p_out:
            self.lbl_phone_in.setText(f"From Phone: {p_out['description']}")
            self.lbl_phone_out.setText(f"To Phone: {p_in['description']}")
            self.badge_phone.set_active(True, "PHONE CONNECTED")
        else:
            self.lbl_phone_in.setText("From Phone: Disconnected")
            self.lbl_phone_out.setText("To Phone: Disconnected")
            self.badge_phone.set_active(False, "DISCONNECTED")

        # Application Checkboxes
        self._update_app_checkboxes(status["app_streams"], status["selected_apps"])

        # Status Indicators
        is_firefox_shared = "firefox" in [a.lower() for a in status["selected_apps"]]
        self.ind_mic_phone.set_active(is_active)
        self.ind_app_phone.set_active(is_active and len(status["selected_apps"]) > 0)
        self.ind_phone_headset.set_active(is_active and (p_out is not None))
        self.ind_feedback.set_active(True, "OK")

        self.tray.update_state(is_active, is_firefox_shared)

        # Update Graph & Diag text
        self._update_graph_text(status)

    def _update_app_checkboxes(self, app_streams: List[Dict[str, Any]], selected_apps: List[str]):
        # Clear existing layout items
        while self.lay_app_checkboxes.count():
            item = self.lay_app_checkboxes.takeAt(0)
            w = item.widget()
            if w:
                w.deleteLater()

        apps_to_show = {}
        for a in app_streams:
            name = a["app_name"] or a["binary"] or a["name"]
            apps_to_show[name] = a

        for app_name in selected_apps:
            if app_name not in apps_to_show:
                apps_to_show[app_name] = {"app_name": app_name, "binary": app_name, "name": app_name}

        for app_key, a_info in apps_to_show.items():
            chk = QCheckBox(f"{app_key} (PipeWire audio stream)")
            is_checked = any(s.lower() in app_key.lower() for s in selected_apps)
            chk.setChecked(is_checked)
            chk.stateChanged.connect(lambda state, name=app_key: self.on_app_toggled(name, state))
            self.lay_app_checkboxes.addWidget(chk)

    def _update_graph_text(self, status: Dict[str, Any]):
        active_apps = ", ".join(status["selected_apps"]) if status["selected_apps"] else "None"
        sink_name = status["selected_sink"] or "Headphones"
        mic_name = status["selected_source"] or "Microphone"
        phone_name = status["phone_in"]["description"] if status["phone_in"] else "Phone"

        txt = f"""
======================================================
                 AUDIO TOPOLOGY GRAPH
======================================================
  [ Selected Apps: {active_apps} ] ──┐
                                     ├──> [ Call_Mix ] ───> [ Phone Input ({phone_name}) ]
  [ Microphone: {mic_name} ] ────────┘

  [ Selected Apps: {active_apps} ] ───> [ Headphones: {sink_name} ]

  [ Phone Output: {phone_name} ] ──────> [ Headphones: {sink_name} ]
======================================================
        """
        self.txt_graph.setText(txt)

    def on_app_toggled(self, app_name: str, state_val: int):
        dry_run = self.chk_dry_run.isChecked()
        if state_val == Qt.Checked:
            self.rc.add_app(app_name, dry_run=dry_run)
        else:
            self.rc.remove_app(app_name, dry_run=dry_run)
        self.refresh_status()

    def on_add_custom_app(self):
        text = self.txt_custom_app.text().strip()
        if text:
            self.rc.add_app(text, dry_run=self.chk_dry_run.isChecked())
            self.txt_custom_app.clear()
            self.refresh_status()

    def toggle_routing(self):
        dry_run = self.chk_dry_run.isChecked()
        status = self.rc.get_status()
        try:
            if status["active"]:
                self.rc.stop_routing(dry_run=dry_run)
                send_notification("Call Audio Manager", "Call audio routing STOPPED.")
            else:
                sel_sink = self.cmb_sinks.currentData()
                sel_source = self.cmb_sources.currentData()
                self.rc.start_routing(sink_name=sel_sink, source_name=sel_source, dry_run=dry_run)
                send_notification("Call Audio Manager", "Call audio routing STARTED.")
        except FeedbackLoopError as fe:
            QMessageBox.critical(self, "Feedback Loop Warning", f"Cannot start routing:\n{str(fe)}")
            self.ind_feedback.set_active(False, "WARNING", is_warning=True)
            send_notification("Call Audio Manager Warning", str(fe), icon="dialog-warning")
        except Exception as e:
            QMessageBox.critical(self, "Error", f"Failed to toggle routing:\n{str(e)}")

        self.refresh_status()

    def toggle_firefox(self):
        status = self.rc.get_status()
        is_shared = "firefox" in [a.lower() for a in status["selected_apps"]]
        if is_shared:
            self.rc.remove_app("firefox", dry_run=self.chk_dry_run.isChecked())
        else:
            self.rc.add_app("firefox", dry_run=self.chk_dry_run.isChecked())
        self.refresh_status()

    def on_volume_change(self):
        dry_run = self.chk_dry_run.isChecked()
        mic_v = self.sld_mic.value()
        app_v = self.sld_app.value()
        phone_v = self.sld_phone.value()

        state = load_state()
        state["volumes"] = {"mic": mic_v/100.0, "app": app_v/100.0, "phone": phone_v/100.0}
        save_state(state)

        # Apply volume changes if routing is active
        status = self.rc.get_status()
        if status["active"]:
            if status["phone_out"]:
                PipeWireLinker.set_volume(status["phone_out"]["name"], phone_v, dry_run=dry_run)

    def on_cleanup(self):
        self.rc.cleanup()
        send_notification("Call Audio Manager", "Reset and cleaned up all audio routing.")
        self.refresh_status()
        QMessageBox.information(self, "Cleanup Complete", "Audio routing reset. All temporary PipeWire links and virtual sinks removed.")

    def refresh_diagnostics(self):
        from call_audio_manager.cli.commands import run_cmd
        out_str = []
        out_str.append("=== WPCTL STATUS ===")
        ret, out, err = run_cmd(["wpctl", "status"], check=False)
        out_str.append(out if ret == 0 else err)

        out_str.append("\n=== PW-LINK LIST ===")
        ret, out, err = run_cmd(["pw-link", "-l"], check=False)
        out_str.append(out if ret == 0 else err)

        self.txt_diag.setText("\n".join(out_str))

    def on_copy_diagnostics(self):
        self.refresh_diagnostics()
        clipboard = QApplication.clipboard()
        clipboard.setText(self.txt_diag.toPlainText())
        QMessageBox.information(self, "Copied", "Diagnostics copied to clipboard!")

    def show_normal(self):
        self.show()
        self.activateWindow()

def run_gui():
    app = QApplication(sys.argv)
    app.setQuitOnLastWindowClosed(False)
    app.setApplicationName("Call Audio Manager")
    app.setDesktopFileName("call-audio-manager.desktop")

    win = MainWindow()
    win.show()
    sys.exit(app.exec())

if __name__ == "__main__":
    run_gui()
