#!/usr/bin/env python3
"""Check all templates and write index.json, the list hv reads. Run it after every change.
--check: write nothing, only say whether index.json is up to date."""
import hashlib, json, pathlib, re, subprocess, sys, tomllib

here = pathlib.Path(__file__).resolve().parent
templates = []
for d in sorted(p.parent for p in here.glob("*/template.toml")):
    t = tomllib.loads((d / "template.toml").read_text())
    assert re.fullmatch(r"[a-z0-9][a-z0-9-]{0,31}", d.name), f"{d.name}: bad name"
    assert t["format"] == 1, f"{d.name}: format"
    readme = d / "README.md"
    assert readme.exists() and readme.read_text().startswith(f"# {d.name}\n"), f"{d.name}: needs a README.md that starts with \"# {d.name}\""
    assert f"({d.name}/README.md)" in (here / "README.md").read_text(), f"{d.name}: missing in the table of README.md"
    scripts = [t["app"]["setup"], t["app"]["status"]] if "app" in t else []
    for s in scripts:
        subprocess.run(["bash", "-n", d / s], check=True)
    files = {f: hashlib.sha256((d / f).read_bytes()).hexdigest() for f in ["template.toml", *scripts]}
    templates.append({"name": d.name, "about": t["about"], "files": files})
text = json.dumps({"format": 1, "templates": templates}, indent=2) + "\n"
index = here / "index.json"
if "--check" in sys.argv:
    sys.exit(0 if index.exists() and index.read_text() == text else "index.json is out of date, run ./make-index.py")
index.write_text(text)
print(f"index.json: {len(templates)} templates")
