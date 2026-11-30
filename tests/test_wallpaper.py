"""Exercise wallpaper source selection without starting a graphical player."""

import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "home/themes/copland/wallpaper.sh"
CONFIG = Path(__file__).resolve().parents[1] / "home/themes/copland/wallpaper.nix"


class WallpaperTests(unittest.TestCase):
    def test_failed_video_uses_static_once_without_hardware_decoding(self):
        result, calls = self.run_failed_player(video_exit=1, fallback_exit=0)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([Path(call[-1]).name for call in calls], ["video.mp4", "static.png"])
        self.assert_static_options(calls[1])

    def test_failed_static_fallback_exits_instead_of_retrying(self):
        result, calls = self.run_failed_player(video_exit=1, fallback_exit=42)
        self.assertEqual(result.returncode, 42, result.stderr)
        self.assertEqual(len(calls), 2)

    def test_successful_video_does_not_start_static_fallback(self):
        result, calls = self.run_failed_player(video_exit=0, fallback_exit=42)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([Path(call[-1]).name for call in calls], ["video.mp4"])

    def test_empty_video_uses_static_without_trying_to_decode_video(self):
        result, calls = self.run_failed_player(video_exit=42, fallback_exit=0, video_bytes=b"")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([Path(call[-1]).name for call in calls], ["static.png"])
        self.assert_static_options(calls[0])

    def assert_static_options(self, call):
        options = [call[index + 1] for index, arg in enumerate(call[:-1]) if arg == "-o"]
        self.assertIn("hwdec=no", options[-1].split())
        self.assertIn("image-display-duration=inf", options[-1].split())
        self.assertIn("no-audio", options[-1].split())
        self.assertNotIn("--hwdec=no", call)

    def test_stopping_process_group_does_not_launch_fallback(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            video = root / "video.mp4"
            video.write_bytes(b"video")
            process = subprocess.Popen([
                "bash", str(SCRIPT), str(video), str(root / "static.png"),
                sys.executable, "-c",
                "import json,sys,time; print(json.dumps(sys.argv[1:]), flush=True); time.sleep(30)",
            ], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True)
            try:
                self.assertEqual(Path(json.loads(process.stdout.readline())[-1]), video)
                os.killpg(process.pid, signal.SIGTERM)
                stdout, _ = process.communicate(timeout=3)
                self.assertEqual(stdout, "")
            finally:
                if process.poll() is None:
                    os.killpg(process.pid, signal.SIGKILL)
                    process.communicate()

    def run_failed_player(self, video_exit, fallback_exit, video_bytes=b"video"):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            video = root / "video.mp4"
            video.write_bytes(video_bytes)
            fallback = root / "static.png"
            fallback.write_bytes(b"static")
            player = (
                "import json,sys; print(json.dumps(sys.argv[1:]), flush=True); "
                f"sys.exit({video_exit} if sys.argv[-1].endswith('.mp4') else {fallback_exit})"
            )
            result = subprocess.run([
                "bash", str(SCRIPT), str(video), str(fallback), sys.executable, "-c", player,
            ], capture_output=True, text=True, timeout=3)
            return result, [json.loads(line) for line in result.stdout.splitlines()]

    def test_uses_downloaded_video_with_spaces_in_path(self):
        self.check_source(video_present=True)

    def test_missing_video_uses_static_fallback(self):
        self.check_source(video_present=False)

    def test_static_fallback_stays_visible_indefinitely(self):
        self.assertIn("image-display-duration=inf", CONFIG.read_text())

    def check_source(self, video_present):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            video = root / "Copland OS [1080p].mp4"
            fallback = root / "static.png"
            fallback.write_bytes(b"static")
            if video_present:
                video.write_bytes(b"video")
            # Capture the argv passed to the external player; no Wayland required.
            result = subprocess.run([
                "bash", str(SCRIPT), str(video), str(fallback), sys.executable,
                "-c", "import json,sys; print(json.dumps(sys.argv[1:]))",
                "-o", "no-config no-audio loop-file=inf image-display-duration=inf vf=fps=30 cache=no demuxer-max-bytes=64MiB demuxer-max-back-bytes=16MiB hwdec=auto-safe",
            ], capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            expected = [
                "-o", "no-config no-audio loop-file=inf image-display-duration=inf vf=fps=30 cache=no demuxer-max-bytes=64MiB demuxer-max-back-bytes=16MiB hwdec=auto-safe",
            ]
            if not video_present:
                expected.extend(["-o", "no-config no-audio terminal=no loop-file=inf image-display-duration=inf hwdec=no"])
            expected.extend(["--auto-stop", "ALL"])
            expected.append(str(video if video_present else fallback))
            self.assertEqual(json.loads(result.stdout), expected)
