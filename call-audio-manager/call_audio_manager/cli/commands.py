import sys
import argparse
import json
from typing import List
from call_audio_manager.backend.routing import RoutingController
from call_audio_manager.backend.pipewire import PipeWireInspector, run_cmd
from call_audio_manager.backend.logger import get_logger

logger = get_logger()

def print_status(rc: RoutingController):
    status = rc.get_status()
    print("========================================")
    print("      CALL AUDIO MANAGER STATUS         ")
    print("========================================")
    print(f"Routing Active   : {'[ YES ]' if status['active'] else '[ NO ]'}")
    print(f"Listening Sink   : {status['selected_sink'] or 'Auto-detect'}")
    print(f"Microphone Source: {status['selected_source'] or 'Auto-detect'}")

    p_in = status['phone_in']
    p_out = status['phone_out']
    p_in_desc = p_in['description'] if p_in else 'Not connected'
    p_out_desc = p_out['description'] if p_out else 'Not connected'

    print(f"Phone To (Input) : {p_in_desc}")
    print(f"Phone From (Out) : {p_out_desc}")
    print(f"Shared Apps      : {', '.join(status['selected_apps']) if status['selected_apps'] else 'None'}")
    print(f"Active Links ({len(status['created_links'])}):")
    for link in status['created_links']:
        print(f"  - {link['src']}  ==>  {link['dst']}")
    print("========================================")

def print_devices():
    inspector = PipeWireInspector()
    print("\n--- Physical Audio Sinks (Output) ---")
    for s in inspector.find_sinks():
        print(f"  [{s['id']}] {s['name']}\n      Desc: {s['description']}")

    print("\n--- Physical Microphones (Input) ---")
    for s in inspector.find_sources():
        print(f"  [{s['id']}] {s['name']}\n      Desc: {s['description']}")

    p_out, p_in = inspector.find_phone_streams()
    print("\n--- Bluetooth Phone Streams ---")
    if p_out:
        print(f"  [From Phone] [{p_out['id']}] {p_out['name']} ({p_out['description']})")
    else:
        print("  [From Phone] None detected")
    if p_in:
        print(f"  [To Phone]   [{p_in['id']}] {p_in['name']} ({p_in['description']})")
    else:
        print("  [To Phone]   None detected")

def print_streams():
    inspector = PipeWireInspector()
    apps = inspector.find_app_streams()
    print("\n--- Active Application Audio Streams ---")
    if not apps:
        print("  No active application playback streams detected.")
    else:
        for a in apps:
            print(f"  [{a['id']}] App: '{a['app_name']}' | Binary: '{a['binary']}' | Node: {a['name']}")

def print_graph():
    inspector = PipeWireInspector()
    p_out, p_in = inspector.find_phone_streams()
    sinks = inspector.find_sinks()
    sources = inspector.find_sources()
    apps = inspector.find_app_streams()

    print("\n" + "="*50)
    print("            AUDIO ROUTING GRAPH")
    print("="*50)

    mic_name = sources[0]['description'] if sources else 'No Microphone'
    headphone_name = sinks[0]['description'] if sinks else 'No Headphones'
    phone_name = p_out['description'] if p_out else 'No Phone'

    print(f"  [ Selected Apps ] ──┐")
    print(f"                       ├──> [ Call_Mix ] ───> [ Phone Input ({phone_name}) ]")
    print(f"  [ Mic ({mic_name}) ] ┘")
    print("")
    print(f"  [ Selected Apps ] ──────> [ Headphones ({headphone_name}) ]")
    print("")
    print(f"  [ Phone Output ({phone_name}) ] ──> [ Headphones ({headphone_name}) ]")
    print("="*50 + "\n")

def print_diagnostics():
    print("========================================")
    print("        CALL AUDIO MANAGER DIAGNOSTICS   ")
    print("========================================")
    print("\n--- WPCTL STATUS ---")
    try:
        ret, out, err = run_cmd(["wpctl", "status"], check=False)
        print(out if ret == 0 else f"Error: {err}")
    except Exception as e:
        print(f"Failed to run wpctl status: {e}")

    print("\n--- PW-LINK LIST ---")
    try:
        ret, out, err = run_cmd(["pw-link", "-l"], check=False)
        print(out if ret == 0 else f"Error: {err}")
    except Exception as e:
        print(f"Failed to run pw-link: {e}")

    print("\n--- PIPEWIRE DUMP NODES ---")
    try:
        inspector = PipeWireInspector()
        for nid, n in inspector.nodes.items():
            print(f"Node [{nid}]: name={n['name']}, class={n['media_class']}, desc={n['description']}")
    except Exception as e:
        print(f"Failed to dump nodes: {e}")
    print("========================================")

def main_cli(args: List[str] = None):
    parser = argparse.ArgumentParser(
        prog="call-audio-manager",
        description="Call Audio Manager - PipeWire audio routing controller for KDE Plasma"
    )

    subparsers = parser.add_subparsers(dest="command", help="Command to run")

    subparsers.add_parser("status", help="Show call audio routing status")
    subparsers.add_parser("list-devices", help="List physical audio sinks, sources, and phone streams")
    subparsers.add_parser("list-streams", help="List active application audio playback streams")

    start_p = subparsers.add_parser("start", help="Start call audio routing")
    start_p.add_argument("--dry-run", action="store_true", help="Simulate routing without executing PipeWire changes")
    start_p.add_argument("--sink", type=str, help="Specific sink name/description to use")
    start_p.add_argument("--source", type=str, help="Specific microphone source name/description to use")

    subparsers.add_parser("stop", help="Stop call audio routing and restore state")
    subparsers.add_parser("cleanup", help="Force emergency cleanup of virtual sinks and links")

    add_p = subparsers.add_parser("add-app", help="Add application to call audio mix")
    add_p.add_argument("app_name", type=str, help="Application name or process binary (e.g. firefox, spotify)")

    rem_p = subparsers.add_parser("remove-app", help="Remove application from call audio mix")
    rem_p.add_argument("app_name", type=str, help="Application name or process binary")

    subparsers.add_parser("graph", help="Show text visualization of audio routing topology")
    subparsers.add_parser("diagnostics", help="Dump PipeWire diagnostics")

    parsed = parser.parse_args(args)
    rc = RoutingController()

    if parsed.command == "status":
        print_status(rc)
    elif parsed.command == "list-devices":
        print_devices()
    elif parsed.command == "list-streams":
        print_streams()
    elif parsed.command == "start":
        rc.start_routing(sink_name=parsed.sink, source_name=parsed.source, dry_run=parsed.dry_run)
        print_status(rc)
    elif parsed.command == "stop":
        rc.stop_routing()
        print("Routing stopped.")
    elif parsed.command == "cleanup":
        rc.cleanup()
        print("Cleanup complete.")
    elif parsed.command == "add-app":
        rc.add_app(parsed.app_name)
        print(f"Added app: {parsed.app_name}")
    elif parsed.command == "remove-app":
        rc.remove_app(parsed.app_name)
        print(f"Removed app: {parsed.app_name}")
    elif parsed.command == "graph":
        print_graph()
    elif parsed.command == "diagnostics":
        print_diagnostics()
    else:
        # Default to GUI if no command supplied
        from call_audio_manager.gui.app import run_gui
        run_gui()

if __name__ == "__main__":
    main_cli()
