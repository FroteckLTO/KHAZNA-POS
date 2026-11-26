"""Reject missing native metadata, stale web output, or broken bundled entrypoints."""
import re
import sys
from zipfile import ZipFile

with ZipFile(sys.argv[1]) as apk:
    assert apk.testzip() is None, "Corrupt APK ZIP data"
    files = set(apk.namelist())
    for required in ("AndroidManifest.xml", "classes.dex", "resources.arsc",
                     "assets/capacitor.config.json", "assets/public/index.html"):
        assert required in files, f"Missing {required}"
    html = apk.read("assets/public/index.html").decode()
    entrypoints = re.findall(r"""(?:src|href)=["']([^"']+\.(?:js|css))["']""", html)
    assert any(path.endswith(".js") for path in entrypoints), "Missing built JavaScript"
    assert "/src/main.tsx" not in html, "Unbuilt development entrypoint"
    for path in entrypoints:
        assert f"assets/public/{path.lstrip('./')}" in files, f"Missing web asset {path}"
    print(f"APK structure and {len(entrypoints)} web entrypoints verified.")
