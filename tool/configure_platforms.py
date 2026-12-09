#!/usr/bin/env python3
"""Apply SHIKHAR branding to Flutter-generated Android and web host files."""
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def configure_android() -> None:
    manifest = ROOT / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    if not manifest.exists():
        return
    text = manifest.read_text(encoding="utf-8")
    text = re.sub(r'android:label="[^"]*"', 'android:label="SHIKHAR"', text, count=1)
    manifest.write_text(text, encoding="utf-8")


def configure_web() -> None:
    index = ROOT / "web" / "index.html"
    if index.exists():
        text = index.read_text(encoding="utf-8")
        text = re.sub(
            r"<title>.*?</title>",
            "<title>SHIKHAR — Learn. Practice. Rise.</title>",
            text,
            count=1,
            flags=re.DOTALL,
        )
        if 'name="theme-color"' not in text:
            text = text.replace("</head>", '  <meta name="theme-color" content="#087F5B" />\n</head>')
        else:
            text = re.sub(r'(<meta name="theme-color" content=")[^"]*(")', r"\g<1>#087F5B\2", text)
        if 'name="description"' not in text:
            text = text.replace(
                "</head>",
                '  <meta name="description" content="Programme-aligned learning for CBSE Classes 6–10 and NDA." />\n</head>',
            )
        index.write_text(text, encoding="utf-8")

    manifest = ROOT / "web" / "manifest.json"
    if manifest.exists():
        data = json.loads(manifest.read_text(encoding="utf-8"))
        data.update(
            {
                "name": "SHIKHAR",
                "short_name": "SHIKHAR",
                "description": "Programme-aligned learning for CBSE Classes 6–10 and NDA.",
                "background_color": "#087F5B",
                "theme_color": "#087F5B",
            }
        )
        manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    configure_android()
    configure_web()
    print("Applied SHIKHAR platform branding.")


if __name__ == "__main__":
    main()
