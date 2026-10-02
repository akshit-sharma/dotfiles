import threading
import time
from typing import List, Callable, Optional, Set
from call_audio_manager.backend.pipewire import PipeWireInspector, PipeWireLinker
from call_audio_manager.backend.logger import get_logger

logger = get_logger()

class DynamicStreamWatcher(threading.Thread):
    """
    Background thread that monitors active PipeWire streams and automatically
    connects selected applications to Call_Mix if their audio streams restart.
    """

    def __init__(self, get_target_apps: Callable[[], List[str]], call_mix_name: str = "Call_Mix", interval: float = 1.5):
        super().__init__(daemon=True, name="DynamicStreamWatcher")
        self.get_target_apps = get_target_apps
        self.call_mix_name = call_mix_name
        self.interval = interval
        self._stop_event = threading.Event()
        self.active_linked_nodes: Set[int] = set()

    def stop(self):
        self._stop_event.set()

    def run(self):
        logger.info("[Watcher] Background dynamic stream watcher started.")
        while not self._stop_event.is_set():
            try:
                self._check_and_reconnect()
            except Exception as e:
                logger.error(f"[Watcher] Error checking streams: {e}")

            # Sleep interval
            self._stop_event.wait(self.interval)
        logger.info("[Watcher] Background dynamic stream watcher stopped.")

    def _check_and_reconnect(self):
        target_apps = [a.lower() for a in self.get_target_apps()]
        if not target_apps:
            return

        inspector = PipeWireInspector()
        app_streams = inspector.find_app_streams()
        current_node_ids = {app["id"] for app in app_streams}

        # Purge stale node IDs
        self.active_linked_nodes = {nid for nid in self.active_linked_nodes if nid in current_node_ids}

        for app in app_streams:
            nid = app["id"]
            app_name = (app.get("app_name") or "").lower()
            binary = (app.get("binary") or "").lower()
            name = (app.get("name") or "").lower()

            matches = any(t in app_name or t in binary or t in name for t in target_apps)
            if matches and nid not in self.active_linked_nodes:
                logger.info(f"[Watcher] Detected unlinked target stream '{app['name']}' (App: '{app['app_name']}', Binary: '{app['binary']}', Node ID: {nid})")
                
                # Fetch ports for this app
                inputs, outputs = inspector.get_ports_for_node(nid)
                if not outputs:
                    continue

                out_port_names = [p["name"] for p in outputs]
                node_name = app["name"]

                # Link to Call_Mix
                linked_any = False
                for p_name in out_port_names:
                    src = f"{node_name}:{p_name}"
                    # Map FL/FR to Call_Mix:playback_FL / playback_FR
                    if "FL" in p_name:
                        dst = f"{self.call_mix_name}:playback_FL"
                    elif "FR" in p_name:
                        dst = f"{self.call_mix_name}:playback_FR"
                    else:
                        dst = f"{self.call_mix_name}:playback_FL"

                    ok = PipeWireLinker.create_link(src, dst)
                    if ok:
                        linked_any = True

                if linked_any:
                    self.active_linked_nodes.add(nid)
                    logger.info(f"[Watcher] Successfully re-linked stream '{node_name}' to {self.call_mix_name}")
