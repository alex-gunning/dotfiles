"""Read the Duo's panel backlights and manage Hyprland's session color filter."""

import json
import os
from pathlib import Path
import subprocess
import sys

BACKLIGHT = Path("/sys/class/backlight")
RUNTIME = Path(os.environ["XDG_RUNTIME_DIR"]) / "void-display"


def run(*command):
    return subprocess.check_output(command, text=True, timeout=3).strip()


def panels():
    for device in BACKLIGHT.iterdir():
        connector = (device / "device").resolve().name
        if connector.endswith(("-eDP-1", "-eDP-2")):
            yield connector[-5:], device, int((device / "max_brightness").read_text())


def brightness(name, percent):
    for output, device, maximum in panels():
        if output == name:
            value = max(1, round(max(5, min(100, percent)) * maximum / 100))
            run("gdbus", "call", "--system", "--dest", "org.freedesktop.login1",
                "--object-path", "/org/freedesktop/login1/session/auto",
                "--method", "org.freedesktop.login1.Session.SetBrightness",
                "backlight", device.name, str(value))
            return
    raise ValueError("Panel unavailable")


def colors():
    path = json.loads(run("hyprctl", "-j", "getoption", "decoration:screen_shader"))["str"]
    if path in ("", "[[EMPTY]]"):
        return [100, 0]
    shader = Path(path)
    if shader.parent == RUNTIME and shader.name in ("0.frag", "1.frag"):
        return json.loads(shader.read_text().splitlines()[1][3:])
    return None  # Another application owns the screen shader.


def apply_colors(contrast, warmth):
    if colors() is None or not (70 <= contrast <= 130 and 0 <= warmth <= 100):
        raise ValueError("Color controls unavailable")
    path = ""
    if (contrast, warmth) != (100, 0):
        RUNTIME.mkdir(mode=0o700, exist_ok=True)
        # Alternate paths so Hyprland reloads the shader on every adjustment.
        files = [RUNTIME / "0.frag", RUNTIME / "1.frag"]
        target = min(files, key=lambda p: p.stat().st_mtime_ns if p.exists() else 0)
        target.write_text(f"""#version 300 es
// [{contrast}, {warmth}]
precision highp float;
in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
void main() {{
    vec4 pixel = texture(tex, v_texcoord);
    vec3 rgb = clamp((pixel.rgb - 0.5) * {contrast / 100:.2f} + 0.5, 0.0, 1.0);
    fragColor = vec4(rgb * vec3(1.0, {1 - warmth * .0015:.4f}, {1 - warmth * .004:.4f}), pixel.a);
}}
""")
        path = str(target)
    result = run("hyprctl", "eval", "hl.config({ decoration = { screen_shader = "
                 + json.dumps(path) + " } })")
    if result != "ok":
        raise ValueError(result)


def main(args):
    if args:
        if args[0] == "colors":
            apply_colors(int(args[1]), int(args[2]))
        else:
            brightness(args[0], int(args[1]))
    levels = {name: round(int((device / "brightness").read_text()) * 100 / maximum)
              for name, device, maximum in panels()}
    print(json.dumps({"levels": levels, "colors": colors()}))


if __name__ == "__main__":
    main(sys.argv[1:])
