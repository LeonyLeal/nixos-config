"""Run the actual placement callback without a graphical session."""

import os
from pathlib import Path
import shutil
import subprocess
import unittest


class MonitorRoutingTests(unittest.TestCase):
    def test_placement_uses_launch_origin_and_steam_window(self):
        lua = os.environ.get("LUA") or shutil.which("lua")
        self.assertIsNotNone(lua, "Lua is required for monitor placement tests")
        root = Path(__file__).resolve().parent.parent
        subprocess.run([lua, str(root / "tests/monitor-routing.lua"),
                        str(root / "home/hyprland/monitor-routing.lua")], check=True)


if __name__ == "__main__":
    unittest.main()
