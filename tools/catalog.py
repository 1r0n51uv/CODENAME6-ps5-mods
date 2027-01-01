#!/usr/bin/env python3
"""tools/catalog.py <owner/repo> <tag>   scrive dist/payloads.json, la sorgente per Payload Manager, dagli ELF in dist/.
Formato: https://github.com/itsPLK/ps5-payload-manager/blob/HEAD/CUSTOM_REPOSITORIES.md"""
import hashlib, json, pathlib, re, subprocess, sys

repo, tag = sys.argv[1:]
root = pathlib.Path(__file__).resolve().parent.parent
payloads = []
for manifest in sorted(root.glob("[!_.]*/*/scripts/*/manifest.ini")):
    folder, mod = manifest.parents[2], manifest.parents[3]
    if not (mod / "test.lua").exists(): continue   # build/, dist/ e simili
    info = dict((p.strip() for p in line.split("=", 1)) for line in manifest.read_text("utf-8").splitlines() if "=" in line)
    elf = root / "dist" / f"{folder.name}-{info['version']}.elf"
    readme = (mod / "README.md").read_text("utf-8")
    intro = re.search(r"^[^#\s].*?\.(?=\s|$)", readme, re.M).group()   # la prima frase del README
    date = subprocess.run(["git", "log", "-1", "--format=%cs", "--", str(manifest)], cwd=root, check=True,
                          capture_output=True, text=True).stdout.strip()
    payloads.append({
        "id": mod.name,   # non cambiarlo: preferiti e autoload dipendono da questo
        "name": info["name"],
        "filename": elf.name,
        "url": f"https://github.com/{repo}/releases/download/{tag}/{elf.name}",
        "description": f"{intro} Installa la mod: lancialo a gioco chiuso, una volta per versione.",
        "version": info["version"],
        "last_update": date,
        "category": "Mod GTA VI",
        "checksum": hashlib.sha256(elf.read_bytes()).hexdigest(),
        "author": info["author"],
        "details_url": f"https://raw.githubusercontent.com/{repo}/main/{mod.name}/README.md",
        "source": f"https://github.com/{repo}",
    })
out = root / "dist/payloads.json"
out.write_text(json.dumps({"name": "CODENAME6 – mod PS5", "payloads": payloads}, ensure_ascii=False, indent=2) + "\n", "utf-8")
print(out.relative_to(root))
