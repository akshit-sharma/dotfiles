#!/usr/bin/env python3
import sys
import os

# Add package root directory to sys.path
pkg_dir = os.path.dirname(os.path.abspath(__file__))
parent_dir = os.path.dirname(pkg_dir)
if parent_dir not in sys.path:
    sys.path.insert(0, parent_dir)

from call_audio_manager.cli.commands import main_cli

def main():
    main_cli(sys.argv[1:])

if __name__ == "__main__":
    main()
