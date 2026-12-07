"""
Builds the README badges into assets/badges/ from the icons in assets/icons/.

The badges are rendered by shields.io (the icons go inside the request as
data URIs) and saved as local SVG files, so the README never depends on an
outside service to show them. Colors come from the Catppuccin Mocha palette.

Usage (from the repo root):
    pip install pillow
    python tools/make_badges.py
"""
import base64
import io
import pathlib
import re
import urllib.parse
import urllib.request

from PIL import Image  # only to recolor PNG icons

ROOT = pathlib.Path(__file__).resolve().parent.parent
ICONS = ROOT / "assets" / "icons"
OUT = ROOT / "assets" / "badges"

# Catppuccin Mocha
BASE, SURFACE0, TEXT = "1e1e2e", "313244", "cdd6f4"
MAUVE, BLUE, GREEN, PEACH, PINK = "cba6f7", "89b4fa", "a6e3a1", "fab387", "f5c2e7"

# Row 1: small two-part badges (label | message)
STATUS = [
    ("status", "status", "building in public", PEACH),
    ("theme", "theme", "catppuccin mocha", MAUVE),
    ("platform", "platform", "windows 11", BLUE),
    ("uninstall", "uninstall", "fully reversible", GREEN),
    ("prs", "PRs", "welcome", PINK),
]

# Row 2: the stack, one badge per tool with its icon.
# recolor: paint a one-color SVG icon with this color, so it shows on the dark badge.
STACK = [
    ("windows11", "Windows 11", "windows11.svg", BLUE),
    ("powershell", "PowerShell 5.1 | 7", "powershell.svg", TEXT),
    ("chocolatey", "Chocolatey", "chocolatey.svg", TEXT),
    ("yasb", "YASB", "yasb.png", None),
    ("flowlauncher", "Flow Launcher", "flowlauncher.png", None),
    ("windhawk", "Windhawk", "windhawk.png", None),
    ("autohotkey", "AutoHotkey", "autohotkey.svg", TEXT),
    ("nerdfonts", "Nerd Fonts", "nerdfonts.png", TEXT),
    ("c", "C", "c.svg", TEXT),
    ("csharp", "C#", "csharp.svg", TEXT),
    ("llvm", "LLVM", "llvm.svg", TEXT),
]

# Footer: contact links. Generic text on purpose: no personal data is sent to shields.io
# (the real username and address live only in the README links and alt text).
CONTACT = [
    ("github", "GitHub", "profile", "github.svg", MAUVE),
    ("linkedin", "LinkedIn", "profile", "linkedin.svg", BLUE),
    ("email", "Email", "contact", "gmail.svg", PEACH),
]


def escape(text):
    """shields.io path escaping: '-' -> '--', '_' -> '__', then URL encoding."""
    return urllib.parse.quote(text.replace("-", "--").replace("_", "__"), safe="")


def logo_data_uri(file, recolor):
    data = (ICONS / file).read_bytes()
    if file.endswith(".svg"):
        svg = data.decode("utf-8")
        if recolor:
            svg = re.sub(r'fill="#[0-9a-fA-F]{3,6}"', f'fill="#{recolor}"', svg)
            if 'fill="' not in svg:  # no fill at all (black by default): set one on the root
                svg = svg.replace("<svg", f'<svg fill="#{recolor}"', 1)
        return "data:image/svg+xml;base64," + base64.b64encode(svg.encode("utf-8")).decode()
    if recolor:
        # Keep the shape (alpha channel) and paint every pixel with one color
        img = Image.open(io.BytesIO(data)).convert("RGBA")
        solid = Image.new("RGBA", img.size, "#" + recolor)
        solid.putalpha(img.getchannel("A"))
        buf = io.BytesIO()
        solid.save(buf, "PNG")
        data = buf.getvalue()
    return "data:image/png;base64," + base64.b64encode(data).decode()


def dark_message(svg):
    """Base-colored text, no shadow, on the pastel message side of a two-part badge."""
    label, sep, message = svg.rpartition('<g transform="scale(.1)">')
    message = re.sub(r'<g aria-hidden="true" fill="#[0-9a-fA-F]+">.*?</g>', "", message)
    message = re.sub(r'<text ([^>]*?)(?: fill="#[0-9a-fA-F]+")?>', rf'<text \1 fill="#{BASE}">', message)
    return label + sep + message


def fetch(url, name, two_part=False):
    req = urllib.request.Request(url, headers={"User-Agent": "badge-builder"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        svg = resp.read().decode("utf-8")
    if two_part:
        svg = dark_message(svg)
    (OUT / f"{name}.svg").write_text(svg, encoding="utf-8")
    print(f"  {name}.svg ({len(svg)} bytes)")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, label, message, color in STATUS:
        url = (f"https://img.shields.io/badge/{escape(label)}-{escape(message)}-{color}"
               f"?style=flat&labelColor={SURFACE0}")
        fetch(url, name, two_part=True)
    for name, text, icon, recolor in STACK:
        logo = urllib.parse.quote(logo_data_uri(icon, recolor), safe="")
        url = (f"https://img.shields.io/badge/-{escape(text)}-{SURFACE0}"
               f"?style=for-the-badge&logo={logo}&logoColor={TEXT}")
        fetch(url, name)
    for name, label, message, icon, color in CONTACT:
        logo = urllib.parse.quote(logo_data_uri(icon, TEXT), safe="")
        url = (f"https://img.shields.io/badge/{escape(label)}-{escape(message)}-{color}"
               f"?style=flat&labelColor={SURFACE0}&logo={logo}")
        fetch(url, name, two_part=True)


if __name__ == "__main__":
    main()
