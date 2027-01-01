#!/usr/bin/env python3
"""tools/mod_header.py <cartella> <manifest.ini o payload.ini> <uscita>   scrive mod.h per installer/main.c.
Sulla console gli script stanno in mods/scripts: VIModLoader 0.36.2 cerca le mod Lua solo li' (docs/ps5.md)."""
import json, pathlib, sys

folder, manifest, out = map(pathlib.Path, sys.argv[1:])
info = dict((p.strip() for p in line.split("=", 1)) for line in manifest.read_text("utf-8").splitlines() if "=" in line)
files = sorted(p for p in folder.rglob("*") if p.is_file())
text = lambda s: json.dumps(str(s), ensure_ascii=False)
place = lambda p: ("mods/" if p.relative_to(folder).parts[0] == "scripts" else "") + p.relative_to(folder).as_posix()
lines = [f"#define MOD_NAME {text(info['name'])}", f"#define MOD_VERSION {text(info['version'])}", f"#define MOD_DIR {text(folder.name)}"]
for i, p in enumerate(files):
    lines.append(f"static const unsigned char file_{i}[] = {{{','.join(map(str, p.read_bytes())) or '0'}}};")
lines.append("static const ModFile mod_files[] = {")
lines += [f"  {{{text(place(p))}, file_{i}, {p.stat().st_size}}}," for i, p in enumerate(files)]
out.write_text("\n".join(lines + ["};", ""]), "utf-8")
