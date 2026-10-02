from typing import List, Dict, Any, Optional, Tuple
from call_audio_manager.backend.logger import get_logger
from call_audio_manager.backend.pipewire import PipeWireInspector, PipeWireLinker
from call_audio_manager.backend.safety import SafetyValidator, FeedbackLoopError
from call_audio_manager.backend.config import load_state, save_state, clear_state
from call_audio_manager.backend.watcher import DynamicStreamWatcher

logger = get_logger()

class RoutingController:
    """Orchestrates PipeWire call audio routing, virtual null sink, links, and cleanup."""

    def __init__(self):
        self.state = load_state()
        self.watcher: Optional[DynamicStreamWatcher] = None

    def get_status(self) -> Dict[str, Any]:
        inspector = PipeWireInspector()
        sinks = inspector.find_sinks()
        sources = inspector.find_sources()
        phone_out, phone_in = inspector.find_phone_streams()
        apps = inspector.find_app_streams()
        state = load_state()

        return {
            "active": state.get("active", False),
            "sinks": sinks,
            "sources": sources,
            "phone_out": phone_out,
            "phone_in": phone_in,
            "app_streams": apps,
            "selected_sink": state.get("selected_sink"),
            "selected_source": state.get("selected_source"),
            "selected_apps": state.get("selected_apps", []),
            "created_links": state.get("created_links", []),
            "null_sink_module_id": state.get("null_sink_module_id")
        }

    def start_routing(
        self,
        sink_name: Optional[str] = None,
        source_name: Optional[str] = None,
        shared_apps: Optional[List[str]] = None,
        dry_run: bool = False
    ) -> Dict[str, Any]:
        """
        Start call audio routing.
        Creates Call_Mix null sink, connects mic and apps to Call_Mix, connects Call_Mix to Phone In,
        and connects Phone Out to Headphones.
        """
        logger.info(f"Starting call routing (dry_run={dry_run})...")

        inspector = PipeWireInspector()
        sinks = inspector.find_sinks()
        sources = inspector.find_sources()
        phone_out, phone_in = inspector.find_phone_streams()

        if not sinks:
            raise RuntimeError("No audio output sinks found!")

        # 1. Select Headphone / Listening Sink
        selected_sink = None
        if sink_name:
            for s in sinks:
                if sink_name.lower() in s["name"].lower() or sink_name.lower() in s["description"].lower():
                    selected_sink = s
                    break
        if not selected_sink:
            # Default to AW725H or first sink
            for s in sinks:
                if "aw725h" in s["name"].lower() or "headset" in s["description"].lower():
                    selected_sink = s
                    break
            if not selected_sink:
                selected_sink = sinks[0]

        # 2. Select Microphone / Input Source
        selected_source = None
        if source_name:
            for s in sources:
                if source_name.lower() in s["name"].lower() or source_name.lower() in s["description"].lower():
                    selected_source = s
                    break
        if not selected_source:
            for s in sources:
                if "aw725h" in s["name"].lower() or "headset" in s["description"].lower() or "mic" in s["description"].lower():
                    selected_source = s
                    break
            if not selected_source and sources:
                selected_source = sources[0]

        if not phone_in or not phone_out:
            logger.warning("Bluetooth phone stream not detected! Ensure Motorola phone is connected via Bluetooth/WirePlumber.")

        phone_in_name = phone_in["name"] if phone_in else None
        phone_out_name = phone_out["name"] if phone_out else None

        # 3. Formulate Proposed Links
        proposed_links: List[Tuple[str, str]] = []
        call_mix_name = "Call_Mix"

        # A) Call_Mix Monitor -> Phone Input
        if phone_in:
            in_ports, _ = inspector.get_ports_for_node(phone_in["id"])
            for p in in_ports:
                p_name = p["name"]
                proposed_links.append((f"{call_mix_name}:monitor_FL", f"{phone_in_name}:{p_name}"))

        # B) Headset Mic -> Call_Mix
        if selected_source:
            _, out_ports = inspector.get_ports_for_node(selected_source["id"])
            for p in out_ports:
                p_name = p["name"]
                proposed_links.append((f"{selected_source['name']}:{p_name}", f"{call_mix_name}:playback_FL"))
                proposed_links.append((f"{selected_source['name']}:{p_name}", f"{call_mix_name}:playback_FR"))

        # C) Phone Output -> Headphone Sink
        if phone_out and selected_sink:
            _, out_ports = inspector.get_ports_for_node(phone_out["id"])
            in_ports, _ = inspector.get_ports_for_node(selected_sink["id"])
            sink_in_map = {p["name"]: p for p in in_ports}
            for p in out_ports:
                p_name = p["name"]
                if "FL" in p_name and "playback_FL" in sink_in_map:
                    proposed_links.append((f"{phone_out_name}:{p_name}", f"{selected_sink['name']}:playback_FL"))
                elif "FR" in p_name and "playback_FR" in sink_in_map:
                    proposed_links.append((f"{phone_out_name}:{p_name}", f"{selected_sink['name']}:playback_FR"))
                else:
                    for sp in sink_in_map:
                        proposed_links.append((f"{phone_out_name}:{p_name}", f"{selected_sink['name']}:{sp}"))

        # D) Shared Applications -> Call_Mix
        app_list = shared_apps if shared_apps is not None else self.state.get("selected_apps", ["firefox"])
        app_streams = inspector.find_app_streams()
        for app in app_streams:
            app_name = (app.get("app_name") or "").lower()
            binary = (app.get("binary") or "").lower()
            name = (app.get("name") or "").lower()
            if any(target.lower() in app_name or target.lower() in binary or target.lower() in name for target in app_list):
                _, out_ports = inspector.get_ports_for_node(app["id"])
                for p in out_ports:
                    p_name = p["name"]
                    if "FL" in p_name:
                        proposed_links.append((f"{app['name']}:{p_name}", f"{call_mix_name}:playback_FL"))
                    elif "FR" in p_name:
                        proposed_links.append((f"{app['name']}:{p_name}", f"{call_mix_name}:playback_FR"))

        # 4. Perform Safety / Feedback Check
        existing_links_tuples = []
        for l in inspector.links.values():
            out_node = inspector.nodes.get(l["output_node_id"])
            in_node = inspector.nodes.get(l["input_node_id"])
            out_port = inspector.ports.get(l["output_port_id"])
            in_port = inspector.ports.get(l["input_port_id"])
            if out_node and in_node and out_port and in_port:
                existing_links_tuples.append(
                    (f"{out_node['name']}:{out_port['name']}", f"{in_node['name']}:{in_port['name']}")
                )

        is_safe, cycle_path = SafetyValidator.check_feedback_loop(
            existing_links_tuples,
            proposed_links,
            phone_out_name or "",
            phone_in_name or ""
        )

        if not is_safe:
            msg = f"Feedback loop detected! Path: {' -> '.join(cycle_path)}"
            logger.error(msg)
            raise FeedbackLoopError(msg)

        # 5. Execute Creation
        created_link_pairs = []
        null_mod_id = PipeWireLinker.create_null_sink(call_mix_name, "Call_Audio_Mix", dry_run=dry_run)

        for src, dst in proposed_links:
            ok = PipeWireLinker.create_link(src, dst, dry_run=dry_run)
            if ok:
                created_link_pairs.append({"src": src, "dst": dst})

        # Save State
        self.state.update({
            "active": True,
            "null_sink_module_id": null_mod_id,
            "created_links": created_link_pairs,
            "selected_sink": selected_sink["name"] if selected_sink else None,
            "selected_source": selected_source["name"] if selected_source else None,
            "phone_input": phone_in_name,
            "phone_output": phone_out_name,
            "selected_apps": app_list
        })
        if not dry_run:
            save_state(self.state)

            # Start Dynamic Stream Watcher
            if not self.watcher or not self.watcher.is_alive():
                self.watcher = DynamicStreamWatcher(
                    get_target_apps=lambda: self.state.get("selected_apps", []),
                    call_mix_name=call_mix_name
                )
                self.watcher.start()

        logger.info(f"Call routing successfully started with {len(created_link_pairs)} links!")
        return self.state

    def stop_routing(self, dry_run: bool = False) -> None:
        """Stop call audio routing and clean up created links and null sink."""
        logger.info(f"Stopping call routing (dry_run={dry_run})...")

        # Stop watcher thread
        if self.watcher:
            self.watcher.stop()
            self.watcher = None

        state = load_state()
        created_links = state.get("created_links", [])
        null_mod_id = state.get("null_sink_module_id")

        # Remove links
        for link_info in created_links:
            src = link_info["src"]
            dst = link_info["dst"]
            PipeWireLinker.remove_link(src, dst, dry_run=dry_run)

        # Remove null sink module
        if null_mod_id:
            PipeWireLinker.remove_null_sink(null_mod_id, dry_run=dry_run)

        if not dry_run:
            clear_state()
            self.state = load_state()

        logger.info("Call routing cleanly stopped.")

    def add_app(self, app_name: str, dry_run: bool = False) -> None:
        """Add an application to shared audio list."""
        state = load_state()
        apps = state.get("selected_apps", [])
        if app_name.lower() not in [a.lower() for a in apps]:
            apps.append(app_name)
            state["selected_apps"] = apps
            save_state(state)
            logger.info(f"Added application '{app_name}' to call sharing list.")

            if state.get("active"):
                # Link newly added app immediately
                inspector = PipeWireInspector()
                call_mix_name = "Call_Mix"
                for app in inspector.find_app_streams():
                    a_name = (app.get("app_name") or "").lower()
                    binary = (app.get("binary") or "").lower()
                    if app_name.lower() in a_name or app_name.lower() in binary:
                        _, out_ports = inspector.get_ports_for_node(app["id"])
                        for p in out_ports:
                            p_name = p["name"]
                            src = f"{app['name']}:{p_name}"
                            dst = f"{call_mix_name}:playback_FL" if "FL" in p_name else f"{call_mix_name}:playback_FR"
                            PipeWireLinker.create_link(src, dst, dry_run=dry_run)
                            state.setdefault("created_links", []).append({"src": src, "dst": dst})
                save_state(state)

    def remove_app(self, app_name: str, dry_run: bool = False) -> None:
        """Remove an application from shared audio list."""
        state = load_state()
        apps = state.get("selected_apps", [])
        apps = [a for a in apps if a.lower() != app_name.lower()]
        state["selected_apps"] = apps
        save_state(state)

        # Unlink matching app streams
        created_links = state.get("created_links", [])
        remaining_links = []
        for l in created_links:
            if app_name.lower() in l["src"].lower():
                PipeWireLinker.remove_link(l["src"], l["dst"], dry_run=dry_run)
            else:
                remaining_links.append(l)
        state["created_links"] = remaining_links
        save_state(state)
        logger.info(f"Removed application '{app_name}' from call sharing list.")

    def cleanup(self) -> None:
        """Crash recovery cleanup: Removes any left-over Call_Mix null sinks or links."""
        logger.info("Executing crash recovery cleanup...")
        self.stop_routing(dry_run=False)

        # Unload any orphan Call_Mix modules via pactl
        try:
            _, out, _ = PipeWireLinker.run_cmd if hasattr(PipeWireLinker, 'run_cmd') else (0, "", "")
            ret, out, err = PipeWireLinker.run_cmd(["pactl", "list", "modules", "short"]) if hasattr(PipeWireLinker, 'run_cmd') else (0, "", "")
            import subprocess
            proc = subprocess.run(["pactl", "list", "modules", "short"], stdout=subprocess.PIPE, text=True)
            for line in proc.stdout.splitlines():
                if "Call_Mix" in line or "module-null-sink" in line and "Call_Audio_Mix" in line:
                    parts = line.split()
                    if parts and parts[0].isdigit():
                        logger.info(f"Cleaning up orphan null-sink module: {parts[0]}")
                        subprocess.run(["pactl", "unload-module", parts[0]])
        except Exception as e:
            logger.error(f"Error during orphan module cleanup: {e}")

        clear_state()
        logger.info("Cleanup completed successfully.")
