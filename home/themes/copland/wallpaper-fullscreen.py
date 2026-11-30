"""Stop the shared wallpaper player while any Hyprland client is fullscreen."""

import json
import subprocess
import sys


def has_fullscreen_client(clients):
    if not isinstance(clients, list):
        raise ValueError("Hyprland did not return a client list")
    return any(
        isinstance(client, dict)
        and isinstance(client.get("fullscreen", 0), (bool, int))
        and client.get("fullscreen", 0) > 0
        for client in clients
    )


def compositor_has_fullscreen_client(hyprctl):
    result = subprocess.run(
        [hyprctl, "-j", "clients"], capture_output=True, text=True, check=True,
    )
    return has_fullscreen_client(json.loads(result.stdout))


def main():
    if sys.argv[1] == "--allow-playback":
        return int(compositor_has_fullscreen_client(sys.argv[2]))

    hyprctl, systemctl = sys.argv[1:3]
    service = sys.argv[3] if len(sys.argv) > 3 else "copland-wallpaper.service"
    action = "stop" if compositor_has_fullscreen_client(hyprctl) else "start"
    subprocess.run(
        [systemctl, "--user", action, service],
        check=True,
    )


if __name__ == "__main__":
    sys.exit(main())
