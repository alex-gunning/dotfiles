#!/usr/bin/env python3
"""Rofi script mode for files and directories under the home directory."""
import os
import shutil
import subprocess
import sys
from pathlib import Path

home = Path.home()
action = os.environ.get("ROFI_RETV", "0")

if action == "0":
    print("\0no-custom\x1ftrue")
    paths = subprocess.check_output(
        ["fd", "--type", "f", "--type", "d", "--color", "never",
         "--strip-cwd-prefix", "--print0"], cwd=home
    )
    for path in paths.decode("utf-8", "replace").split("\0"):
        # Control characters can split Rofi rows or inject row options.
        if not path or any(c in path for c in "\n\r\x1f"):
            continue
        folder = path.endswith("/")
        parent, _, name = path.rstrip("/").rpartition("/")
        label = name + ("/" if folder else "")
        if parent:
            label += "   —   " + parent
        icon = "folder" if folder else "text-x-generic"
        print(f"{path}\0display\x1f{label}\x1ficon\x1f{icon}")
elif action == "1":
    path = home / sys.argv[1]
    if path.is_relative_to(home) and ".." not in path.parts and path.exists():
        opener = ["xdg-open"] if shutil.which("xdg-open") else ["gio", "open"]
        subprocess.Popen([*opener, str(path)], stdin=subprocess.DEVNULL,
                         stdout=subprocess.DEVNULL, start_new_session=True)
