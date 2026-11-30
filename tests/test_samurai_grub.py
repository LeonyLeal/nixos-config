"""Protect generated boot entries when translating their display labels."""

import importlib.util
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch


source = Path(__file__).resolve().parents[1] / "modules/boot/samurai-champloo/localize-grub.py"
spec = importlib.util.spec_from_file_location("samurai_grub", source)
grub = importlib.util.module_from_spec(spec)
spec.loader.exec_module(grub)

CONFIG = '''menuentry "NixOS" --class nixos --unrestricted {
  true
}
submenu "NixOS - All configurations" --class submenu {
  menuentry "NixOS - Configuration 71 (2026-11-22 - 26.05)" --class nixos {
    linux ($drive1)/kernels/bzImage quiet
    initrd ($drive1)/kernels/initrd
  }
}
menuentry "Windows Boot Manager" --class windows {
  chainloader /EFI/Microsoft/Boot/bootmgfw.efi
}
'''


class SamuraiGrubTests(unittest.TestCase):
    def test_translation_changes_only_matching_labels(self):
        expected = CONFIG.replace("NixOS - All configurations", "Gerações anteriores").replace(
            "NixOS - Configuration 71 (2026-11-22 - 26.05)", "Geração 71  22/11/2026"
        )
        self.assertEqual(grub.localize(CONFIG, "NixOS"), expected)
        self.assertEqual(grub.localize(expected, "NixOS"), expected)

    def test_invalid_output_preserves_the_original_configuration(self):
        with TemporaryDirectory() as folder:
            config = Path(folder) / "grub.cfg"
            config.write_text(CONFIG, encoding="utf-8")
            with patch.object(grub.subprocess, "run", side_effect=subprocess.CalledProcessError(1, "check")):
                with self.assertRaises(subprocess.CalledProcessError):
                    grub.rewrite(config, "check", "NixOS")
            self.assertEqual(config.read_text(encoding="utf-8"), CONFIG)
            self.assertEqual(list(Path(folder).iterdir()), [config])


if __name__ == "__main__":
    unittest.main()
