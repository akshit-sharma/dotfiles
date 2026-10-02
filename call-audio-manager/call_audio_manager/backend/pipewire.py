import json
import subprocess
from typing import Dict, Any, List, Optional, Tuple
from call_audio_manager.backend.logger import get_logger

logger = get_logger()

def run_cmd(cmd: List[str], check: bool = True) -> Tuple[int, str, str]:
    """Execute command and return (returncode, stdout, stderr)."""
    try:
        proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, check=check)
        return proc.returncode, proc.stdout, proc.stderr
    except subprocess.CalledProcessError as e:
        logger.error(f"Command failed: {' '.join(cmd)}: {e.stderr}")
        if check:
            raise
        return e.returncode, e.stdout, e.stderr

def get_pw_dump() -> List[Dict[str, Any]]:
    """Fetch current PipeWire state using pw-dump."""
    ret, out, err = run_cmd(["pw-dump"], check=True)
    return json.loads(out)

class PipeWireInspector:
    """Inspects PipeWire nodes, ports, and links."""

    def __init__(self, dump_data: Optional[List[Dict[str, Any]]] = None):
        self.data = dump_data if dump_data is not None else get_pw_dump()
        self._parse()

    def refresh(self):
        self.data = get_pw_dump()
        self._parse()

    def _parse(self):
        self.nodes: Dict[int, Dict[str, Any]] = {}
        self.ports: Dict[int, Dict[str, Any]] = {}
        self.links: Dict[int, Dict[str, Any]] = {}
        self.ports_by_node: Dict[int, List[Dict[str, Any]]] = {}

        for item in self.data:
            itype = item.get("type")
            if itype == "PipeWire:Interface:Node":
                nid = item["id"]
                props = item.get("info", {}).get("props", {})
                self.nodes[nid] = {
                    "id": nid,
                    "name": props.get("node.name", f"node-{nid}"),
                    "description": props.get("node.description") or props.get("node.name") or f"Node {nid}",
                    "media_class": props.get("media.class", ""),
                    "app_name": props.get("application.name", ""),
                    "binary": props.get("application.process.binary", ""),
                    "device_name": props.get("device.name", ""),
                    "props": props,
                    "raw": item
                }
            elif itype == "PipeWire:Interface:Port":
                pid = item["id"]
                props = item.get("info", {}).get("props", {})
                nid = props.get("node.id")
                direction = item.get("info", {}).get("direction") # 0=Input, 1=Output or "Input"/"Output"
                dir_str = "Input" if direction in (0, "Input") else "Output"
                port_data = {
                    "id": pid,
                    "node_id": nid,
                    "name": props.get("port.name", f"port-{pid}"),
                    "direction": dir_str,
                    "channel": props.get("audio.channel", "MONO"),
                    "props": props
                }
                self.ports[pid] = port_data
                if nid not in self.ports_by_node:
                    self.ports_by_node[nid] = []
                self.ports_by_node[nid].append(port_data)

            elif itype == "PipeWire:Interface:Link":
                lid = item["id"]
                info = item.get("info", {})
                self.links[lid] = {
                    "id": lid,
                    "output_node_id": info.get("output-node-id"),
                    "output_port_id": info.get("output-port-id"),
                    "input_node_id": info.get("input-node-id"),
                    "input_port_id": info.get("input-port-id"),
                    "state": info.get("state")
                }

    def find_sinks(self) -> List[Dict[str, Any]]:
        """Find physical audio playback sinks."""
        sinks = []
        for n in self.nodes.values():
            if n["media_class"] == "Audio/Sink":
                sinks.append(n)
        return sinks

    def find_sources(self) -> List[Dict[str, Any]]:
        """Find physical microphones / input sources (excluding monitors)."""
        sources = []
        for n in self.nodes.values():
            if n["media_class"] == "Audio/Source":
                if "monitor" not in n["name"].lower():
                    sources.append(n)
        return sources

    def find_phone_streams(self) -> Tuple[Optional[Dict[str, Any]], Optional[Dict[str, Any]]]:
        """
        Find Bluetooth phone streams.
        Returns (phone_output_stream, phone_input_stream).
        phone_output_stream: Audio FROM phone (Stream/Output/Audio, bluez_input)
        phone_input_stream: Audio TO phone (Stream/Input/Audio, bluez_output)
        """
        phone_out = None
        phone_in = None

        for n in self.nodes.values():
            mc = n["media_class"]
            name = n["name"]
            dev = n["device_name"]
            desc = n["description"]

            # Phone incoming audio (FROM phone to PC)
            if mc == "Stream/Output/Audio":
                if "bluez_input" in name or "bluez" in dev or "fusion" in desc.lower() or "phone" in desc.lower():
                    phone_out = n

            # Phone outgoing audio (FROM PC to phone)
            elif mc == "Stream/Input/Audio":
                if "bluez_output" in name or "bluez" in dev or "fusion" in desc.lower() or "phone" in desc.lower():
                    phone_in = n

        return phone_out, phone_in

    def find_app_streams(self) -> List[Dict[str, Any]]:
        """Find active application audio playback streams (e.g. Firefox, Spotify, mpv)."""
        apps = []
        phone_out, _ = self.find_phone_streams()
        phone_out_id = phone_out["id"] if phone_out else None

        for n in self.nodes.values():
            if n["media_class"] == "Stream/Output/Audio":
                if n["id"] == phone_out_id:
                    continue
                name = n["name"]
                app_name = n["app_name"]
                if name in ["Dummy-Driver", "Freewheel-Driver"]:
                    continue
                # Exclude internal loopbacks
                if "loopback" in name.lower() or "call_mix" in name.lower():
                    continue
                apps.append(n)
        return apps

    def get_ports_for_node(self, node_id: int) -> Tuple[List[Dict[str, Any]], List[Dict[str, Any]]]:
        """Return (input_ports, output_ports) for a node ID."""
        ports = self.ports_by_node.get(node_id, [])
        inputs = [p for p in ports if p["direction"] == "Input"]
        outputs = [p for p in ports if p["direction"] == "Output"]
        return inputs, outputs

    def get_port_full_names(self, node_name: str, ports: List[Dict[str, Any]]) -> List[str]:
        """Format port names as 'node_name:port_name'."""
        return [f"{node_name}:{p['name']}" for p in ports]


class PipeWireLinker:
    """Manages creation and removal of PipeWire links and virtual null sinks."""

    @staticmethod
    def create_link(src_port: str, dst_port: str, dry_run: bool = False) -> bool:
        """Create a pw-link from src_port to dst_port."""
        cmd = ["pw-link", src_port, dst_port]
        if dry_run:
            logger.info(f"[DRY-RUN] Executing: {' '.join(cmd)}")
            return True
        logger.info(f"Creating link: {src_port} -> {dst_port}")
        ret, out, err = run_cmd(cmd, check=False)
        if ret != 0:
            logger.warning(f"pw-link warning ({src_port} -> {dst_port}): {err.strip()}")
            return False
        return True

    @staticmethod
    def remove_link(src_port: str, dst_port: str, dry_run: bool = False) -> bool:
        """Remove a pw-link from src_port to dst_port."""
        cmd = ["pw-link", "-d", src_port, dst_port]
        if dry_run:
            logger.info(f"[DRY-RUN] Executing: {' '.join(cmd)}")
            return True
        logger.info(f"Removing link: {src_port} -> {dst_port}")
        ret, out, err = run_cmd(cmd, check=False)
        return ret == 0

    @staticmethod
    def create_null_sink(sink_name: str = "Call_Mix", description: str = "Call_Audio_Mix", dry_run: bool = False) -> Optional[int]:
        """Create a virtual null sink using pactl."""
        cmd = [
            "pactl", "load-module", "module-null-sink",
            f"sink_name={sink_name}",
            f"sink_properties=device.description=\"{description}\""
        ]
        if dry_run:
            logger.info(f"[DRY-RUN] Executing: {' '.join(cmd)}")
            return 99999

        logger.info(f"Creating null sink '{sink_name}'...")
        ret, out, err = run_cmd(cmd, check=False)
        if ret == 0 and out.strip().isdigit():
            mod_id = int(out.strip())
            logger.info(f"Null sink module loaded with ID: {mod_id}")
            return mod_id
        logger.error(f"Failed to create null sink: {err.strip()}")
        return None

    @staticmethod
    def remove_null_sink(module_id: int, dry_run: bool = False) -> bool:
        """Unload a pactl module by ID."""
        cmd = ["pactl", "unload-module", str(module_id)]
        if dry_run:
            logger.info(f"[DRY-RUN] Executing: {' '.join(cmd)}")
            return True

        logger.info(f"Unloading null sink module ID: {module_id}")
        ret, out, err = run_cmd(cmd, check=False)
        return ret == 0

    @staticmethod
    def set_volume(node_target: str, volume_percent: int, dry_run: bool = False) -> bool:
        """Set volume of a node using wpctl set-volume target volume_val."""
        vol_float = round(volume_percent / 100.0, 2)
        cmd = ["wpctl", "set-volume", node_target, str(vol_float)]
        if dry_run:
            logger.info(f"[DRY-RUN] Executing: {' '.join(cmd)}")
            return True

        ret, out, err = run_cmd(cmd, check=False)
        return ret == 0
