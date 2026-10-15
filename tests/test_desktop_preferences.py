import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parent.parent / "home/desktop/apply-theme.py"
spec = importlib.util.spec_from_file_location("desktop_preferences", SCRIPT)
preferences = importlib.util.module_from_spec(spec)
spec.loader.exec_module(preferences)


class DesktopPreferencesTests(unittest.TestCase):
    def test_monitor_isolation_preserves_other_preferences(self):
        with tempfile.TemporaryDirectory() as directory:
            settings = Path(directory) / "settings.json"
            preset = Path(directory) / "preset.json"
            original = {"dockIsolateDisplays": False, "dockEnabled": True,
                        "dockPosition": 3, "barConfigs": [{"id": "main"}]}
            settings.write_text(json.dumps(original))
            preset.write_text(json.dumps({"dockIsolateDisplays": True}))
            preferences.apply_settings(preset, settings)
            self.assertEqual(json.loads(settings.read_text()), original | {"dockIsolateDisplays": True})
            preferences.apply_settings(preset, settings)
            self.assertEqual(json.loads(settings.with_suffix(".json.pre-desktop").read_text()), original)


if __name__ == "__main__":
    unittest.main()
