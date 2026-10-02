from typing import List, Dict, Set, Tuple, Optional
from call_audio_manager.backend.logger import get_logger

logger = get_logger()

class FeedbackLoopError(Exception):
    """Raised when audio routing would create a feedback loop."""
    pass

class SafetyValidator:
    """Validates audio graph to ensure feedback loops do not exist."""

    @staticmethod
    def check_feedback_loop(
        existing_links: List[Tuple[str, str]],
        proposed_links: List[Tuple[str, str]],
        phone_out_node: str,
        phone_in_node: str
    ) -> Tuple[bool, List[str]]:
        """
        Builds directed graph of audio flow and checks if phone_out_node can reach phone_in_node.

        Links are tuples of (src_port_full, dst_port_full).
        Node names are extracted by taking the part before the colon ':'.

        Returns (is_safe, cycle_path).
        If is_safe is False, cycle_path contains the node sequence phone_out -> ... -> phone_in.
        """
        if not phone_out_node or not phone_in_node:
            return True, []

        adj: Dict[str, Set[str]] = {}

        def add_edge(src_full: str, dst_full: str):
            src_node = src_full.split(":")[0] if ":" in src_full else src_full
            dst_node = dst_full.split(":")[0] if ":" in dst_full else dst_full
            if src_node not in adj:
                adj[src_node] = set()
            adj[src_node].add(dst_node)

        # Build graph from existing and proposed links
        for src, dst in existing_links:
            add_edge(src, dst)
        for src, dst in proposed_links:
            add_edge(src, dst)

        phone_out_base = phone_out_node.split(":")[0]
        phone_in_base = phone_in_node.split(":")[0]

        # Standard BFS/DFS for reachability from phone_out_base to phone_in_base
        visited = set()
        parent = {}
        queue = [phone_out_base]
        visited.add(phone_out_base)

        found_loop = False

        while queue:
            curr = queue.pop(0)
            if curr == phone_in_base:
                found_loop = True
                break

            for neighbor in adj.get(curr, []):
                if neighbor not in visited:
                    visited.add(neighbor)
                    parent[neighbor] = curr
                    queue.append(neighbor)

        if found_loop:
            # Reconstruct cycle path
            path = []
            curr = phone_in_base
            while curr in parent:
                path.append(curr)
                curr = parent[curr]
            path.append(phone_out_base)
            path.reverse()
            logger.warning(f"FEEDBACK LOOP DETECTED! Path: {' -> '.join(path)}")
            return False, path

        return True, []
