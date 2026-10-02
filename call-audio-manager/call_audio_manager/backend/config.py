import json
import os
from pathlib import Path
from typing import Dict, Any, List

def get_runtime_dir() -> Path:
    xdg_runtime = os.environ.get("XDG_RUNTIME_DIR")
    if xdg_runtime:
        base = Path(xdg_runtime)
    else:
        uid = os.getuid()
        base = Path(f"/tmp/call-audio-manager-{uid}")
    
    runtime_dir = base / "call-audio-manager"
    runtime_dir.mkdir(parents=True, exist_ok=True)
    return runtime_dir

def get_state_file() -> Path:
    return get_runtime_dir() / "state.json"

def load_state() -> Dict[str, Any]:
    state_file = get_state_file()
    if not state_file.exists():
        return {
            "active": False,
            "null_sink_module_id": None,
            "loopback_module_ids": [],
            "created_links": [],
            "selected_sink": None,
            "selected_source": None,
            "phone_input": None,
            "phone_output": None,
            "selected_apps": [],
            "volumes": {
                "mic": 1.0,
                "app": 0.6,
                "phone": 1.0,
                "monitor": 1.0
            }
        }
    try:
        with open(state_file, "r", encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {"active": False, "created_links": [], "loopback_module_ids": [], "selected_apps": []}

def save_state(state: Dict[str, Any]) -> None:
    state_file = get_state_file()
    tmp_file = state_file.with_suffix(".tmp")
    with open(tmp_file, "w", encoding="utf-8") as f:
        json.dump(state, f, indent=2)
    os.replace(tmp_file, state_file)

def clear_state() -> None:
    state_file = get_state_file()
    if state_file.exists():
        try:
            state_file.unlink()
        except OSError:
            pass
