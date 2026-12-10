#!/usr/bin/env python3
"""Apply SHIKHAR branding and recovery links to generated platform hosts."""
from __future__ import annotations

import json
import plistlib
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


def configure_ios() -> None:
    plist = ROOT / "ios" / "Runner" / "Info.plist"
    if plist.exists():
        data = plistlib.loads(plist.read_bytes())
        data["CFBundleDisplayName"] = "SHIKHAR"
        data["CFBundleName"] = "shikhar"
        data["CFBundleURLTypes"] = [
            {
                "CFBundleTypeRole": "Editor",
                "CFBundleURLName": "com.shikhar.auth",
                "CFBundleURLSchemes": ["shikhar"],
            }
        ]
        plist.write_bytes(plistlib.dumps(data, sort_keys=False))

    podfile = ROOT / "ios" / "Podfile"
    if podfile.exists():
        text = podfile.read_text(encoding="utf-8")
        text = re.sub(r"platform :ios, '[^']+'", "platform :ios, '13.0'", text, count=1)
        podfile.write_text(text, encoding="utf-8")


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
        description = 'Programme-aligned learning for CBSE Classes 6–10 and NDA.'
        if 'name="description"' in text:
            text = re.sub(r'(<meta name="description" content=")[^"]*(")', rf"\g<1>{description}\2", text)
        else:
            text = text.replace("</head>", f'  <meta name="description" content="{description}" />\n</head>')
        text = re.sub(r'apple-mobile-web-app-title" content="[^"]*"', 'apple-mobile-web-app-title" content="SHIKHAR"', text)
        text = re.sub(r"\s*<!-- <meta name=\"viewport\".*? -->", "", text, flags=re.DOTALL)
        if 'name="viewport"' not in text:
            text = text.replace("</head>", '  <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover" />\n</head>')
        registration = """  <script id="shikhar-pwa-register">
    window.addEventListener('beforeinstallprompt', function (event) {
      event.preventDefault();
      window.shikharInstallPrompt = event;
    });
    window.addEventListener('appinstalled', function () {
      window.shikharInstallPrompt = null;
    });
    if ('serviceWorker' in navigator) {
      window.addEventListener('load', function () {
        navigator.serviceWorker.register('flutter_service_worker.js').catch(function () {});
      });
    }
  </script>"""
        if 'id="shikhar-pwa-register"' in text:
            text = re.sub(r'<script id="shikhar-pwa-register">.*?</script>', registration, text, count=1, flags=re.DOTALL)
            text = text.replace("</script>\n</head>\n</head>", "</script>\n</head>")
        else:
            text = text.replace("</head>", registration + "\n</head>")
        index.write_text(text, encoding="utf-8")

    manifest = ROOT / "web" / "manifest.json"
    if manifest.exists():
        data = json.loads(manifest.read_text(encoding="utf-8"))
        data.update(
            {
                "name": "SHIKHAR",
                "short_name": "SHIKHAR",
                "description": "Programme-aligned learning for CBSE Classes 6–10 and NDA.",
                "background_color": "#F7FAF8",
                "theme_color": "#087F5B",
                "display": "standalone",
                "start_url": ".",
                "scope": ".",
            }
        )
        manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    configure_android()
    configure_ios()
    configure_web()
    print("Applied SHIKHAR platform branding.")


if __name__ == "__main__":
    main()
