#!/usr/bin/env python3
"""Export the clean-room, non-GPL lexicon from index.html into ios/Resources/lexicon.json
and generate an App Store–compliant opaque 1024x1024 AppIcon PNG (no alpha channel)."""

import json
import os
import re
from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
HTML_PATH = os.path.join(REPO, "index.html")
RES_DIR = os.path.join(REPO, "ios", "Resources")
ICONSET_DIR = os.path.join(RES_DIR, "Assets.xcassets", "AppIcon.appiconset")
os.makedirs(ICONSET_DIR, exist_ok=True)

with open(HTML_PATH, encoding="utf-8") as f:
    html = f.read()

def extract_str(name):
    m = re.search(rf'const {name}="((?:[^"\\]|\\.)*)";', html)
    if not m:
        raise RuntimeError(f"Could not find const {name}")
    return m.group(1)

def extract_json(name):
    m = re.search(rf'const {name}=(\[.*?\]);', html)
    if not m:
        raise RuntimeError(f"Could not find const {name}")
    return json.loads(m.group(1))

comp_s = extract_str("COMP_S")
char_s = extract_str("CHAR_S")
word_s = extract_str("WORD_S")
idiom_s = extract_str("IDIOM_S")
py_s = extract_str("PY_S")
set_s = extract_json("SET_S")

# Parse pinyin map
py_map = {}
for tok in py_s.split(" "):
    if len(tok) >= 2:
        py_map[tok[0]] = tok[1:]

# Parse components (radical, strokes, element)
components = {}
for tok in comp_s.split(" "):
    if not tok:
        continue
    m = re.match(r"^(.)(\d+)(.+)$", tok)
    if m:
        components[m.group(1)] = {"strokes": int(m.group(2)), "element": m.group(3)}

# Parse characters
characters = []
for tok in char_s.split(" "):
    if len(tok) < 3:
        continue
    ch = tok[0]
    tier = int(tok[-1])
    parts = list(tok[1:-1])
    el = "无"
    for p in parts:
        if p in components and components[p]["element"] != "无":
            el = components[p]["element"]
            break
    strokes = sum(components[p]["strokes"] if p in components else 3 for p in parts)
    characters.append({
        "char": ch,
        "parts": parts,
        "tier": tier,
        "element": el,
        "strokes": strokes,
        "pinyin": py_map.get(ch, ""),
    })

words = [w for w in word_s.split(" ") if len(w) == 2]
idioms = []
for tok in idiom_s.split("|"):
    parts = tok.split(",")
    if len(parts) >= 2 and parts[0]:
        idioms.append({
            "word": parts[0],
            "pinyin": parts[1],
            "definition": ",".join(parts[2:]) if len(parts) > 2 else "",
        })

sets = [{"level": int(lv), "components": list(ps)} for lv, ps in set_s]

lexicon = {
    "version": 1,
    "license": "Clean-room handwritten decompositions + Unicode Unihan V3 + jieba MIT + chinese-xinhua MIT (0 GPL)",
    "components": components,
    "characters": characters,
    "words": words,
    "idioms": idioms,
    "sets": sets,
}

out_json = os.path.join(RES_DIR, "lexicon.json")
with open(out_json, "w", encoding="utf-8") as f:
    json.dump(lexicon, f, ensure_ascii=False, separators=(",", ":"))

# Also copy into Swift Package resources for unit tests
pkg_res = os.path.join(REPO, "ios", "Sources", "RadicalStrikeCore", "Resources")
os.makedirs(pkg_res, exist_ok=True)
with open(os.path.join(pkg_res, "lexicon.json"), "w", encoding="utf-8") as f:
    json.dump(lexicon, f, ensure_ascii=False, separators=(",", ":"))

# Generate opaque 1024x1024 App Store AppIcon (RGB, no alpha channel)
src_icon = os.path.join(REPO, "icon-512.png")
im = Image.open(src_icon).convert("RGBA")
bg = Image.new("RGBA", im.size, (239, 230, 212, 255))
flat = Image.alpha_composite(bg, im).convert("RGB")
icon_1024 = flat.resize((1024, 1024), Image.Resampling.LANCZOS)
icon_1024.save(os.path.join(ICONSET_DIR, "AppIcon-1024.png"), format="PNG")

with open(os.path.join(ICONSET_DIR, "Contents.json"), "w", encoding="utf-8") as f:
    json.dump({
        "images": [
            {
                "filename": "AppIcon-1024.png",
                "idiom": "universal",
                "platform": "ios",
                "size": "1024x1024",
            }
        ],
        "info": {"author": "xcode", "version": 1},
    }, f, indent=2)

with open(os.path.join(RES_DIR, "Assets.xcassets", "Contents.json"), "w", encoding="utf-8") as f:
    json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)

print(f"Exported lexicon.json: {len(components)} components, {len(characters)} chars, {len(words)} words, {len(idioms)} idioms, {len(sets)} sets")
print(f"Generated opaque 1024x1024 AppIcon at {ICONSET_DIR}/AppIcon-1024.png")
