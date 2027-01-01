#!/usr/bin/env python3
"""tools/catalog.py <owner/repo> <tag>   scrive dist/payloads.json e dist/icons.json, la sorgente per Payload Manager, dagli ELF in dist/.
Formato: https://github.com/itsPLK/ps5-payload-manager/blob/HEAD/CUSTOM_REPOSITORIES.md"""
import base64, hashlib, json, pathlib, re, subprocess, sys

repo, tag = sys.argv[1:]
root = pathlib.Path(__file__).resolve().parent.parent
release = f"https://github.com/{repo}/releases/download/{tag}"
rev = re.search(r"^INSTALLER_REV=(\d+)", (root / "tools/versions.env").read_text("utf-8"), re.M).group(1)
sha256 = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
read_ini = lambda p: dict((x.strip() for x in line.split("=", 1)) for line in p.read_text("utf-8").splitlines() if "=" in line)
payloads, icons = [], {}
for manifest in sorted(root.glob("[!_.]*/*/scripts/*/manifest.ini")):
    folder, mod = manifest.parents[2], manifest.parents[3]
    if not (mod / "test.lua").exists() or (mod / "BOZZA").exists(): continue   # build/, dist/ e simili; mod non ancora da pubblicare
    info = read_ini(manifest)
    elf = root / "dist" / f"{folder.name}-{info['version']}-r{rev}.elf"
    readme = (mod / "README.md").read_text("utf-8")
    intro = re.search(r"^[^#\s].*?\.(?=\s|$)", readme, re.M).group()   # la prima frase del README
    date = subprocess.run(["git", "log", "-1", "--format=%cs", "--", str(manifest)], cwd=root, check=True,
                          capture_output=True, text=True).stdout.strip()
    logo = manifest.parent / "logo.png"     # il logo della mod, se c'e', e' anche la sua icona
    if logo.exists():
        icons[mod.name] = "data:image/png;base64," + base64.b64encode(logo.read_bytes()).decode()
        if len(icons[mod.name]) > 12288: sys.exit(f"{logo}: troppo grande per Payload Manager")
    payloads.append({
        **({"icon_key": mod.name} if logo.exists() else {}),
        "id": mod.name,   # non cambiarlo: preferiti e autoload dipendono da questo
        "name": info["name"],
        "filename": elf.name,
        "url": f"{release}/{elf.name}",
        "description": f"{intro} Installa la mod: lancialo a gioco chiuso, una volta per versione.",
        "version": info["version"],
        "last_update": date,
        "category": "Mod GTA VI",
        "checksum": sha256(elf),
        "author": info["author"],
        "details_url": f"https://raw.githubusercontent.com/{repo}/main/{mod.name}/README.md",
        "source": f"https://github.com/{repo}",
    })
for ini in sorted(root.glob("payloads/*/payload.ini")):
    info, name = read_ini(ini), ini.parent.name
    installer = "install" in info
    elf = root / "dist" / (f"{name}_{info['version']}" + (f"-r{rev}" if installer else "") + ".elf")
    if not installer and sha256(elf) != info["sha256"]: sys.exit(f"{elf.name}: lo SHA-256 non e' quello di {ini}")
    payloads.append({
        "id": name,
        "name": info["name"],
        "filename": elf.name,
        "url": f"{release}/{elf.name}",
        "description": info["description"],
        "version": info["version"],
        "last_update": info["date"],
        "category": info["category"],
        "checksum": sha256(elf),
        "author": info["author"],
        "details_url": f"https://raw.githubusercontent.com/{repo}/main/payloads/{name}/README.md",
        "source": f"{info['repo']}/tree/{info['commit']}",
    })
out = root / "dist/payloads.json"
out.write_text(json.dumps({"name": "CODENAME6 – mod PS5", "icons_url": f"{release}/icons.json", "payloads": payloads}, ensure_ascii=False, indent=2) + "\n", "utf-8")
(root / "dist/icons.json").write_text(json.dumps({"icons": icons}, indent=2) + "\n", "utf-8")
print(out.relative_to(root))
