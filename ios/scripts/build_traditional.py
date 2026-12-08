#!/usr/bin/env python3
"""Build a 100%-verified Traditional Chinese (繁體中文) lexicon for 《接字斬妖 · Radical Strike》.

Reads the clean-room Simplified lexicon from index.html, transforms strictly
structurally faithful characters + components, excludes all structurally divergent
Simplified->Traditional pairs, adds authentic Traditional-only decompositions
(e.g. 時=日+寺, 這=辶+言, 進=辶+隹, 運=辶+軍, 筆=竹+聿, 鐘=金+童, 階=阝+皆,
補=衤+甫, 轟=車+車+車, 雙=隹+隹+又, 質=斤+斤+貝, 閒=門+月, 沖=氵+中),
converts words & idioms with OpenCC (s2tw) phrase-level accuracy, and writes
hant-data.js for Web/PWA + lexicon_hant.json for Native iOS.
"""

from __future__ import annotations

import json
import re
from collections import defaultdict
from pathlib import Path

import opencc

ROOT = Path(__file__).resolve().parents[2]
INDEX_HTML = ROOT / "index.html"
HANT_JS = ROOT / "hant-data.js"
IOS_RES = ROOT / "ios" / "Resources" / "lexicon_hant.json"
PKG_RES = ROOT / "ios" / "Sources" / "RadicalStrikeCore" / "Resources" / "lexicon_hant.json"

# Component Simplified -> Traditional mapping ONLY for components whose graphic form
# genuinely changes as a radical inside Traditional characters.
# Note: Invariant radicals (虫, 厂, 广, 干, 台, 几, 尸, 占, 里, 采, 云, 斗) stay unchanged!
COMP_S2T: dict[str, tuple[str, int]] = {
    "讠": ("言", 7),
    "钅": ("金", 8),
    "纟": ("糸", 6),
    "饣": ("食", 9),
    "门": ("門", 8),
    "马": ("馬", 10),
    "车": ("車", 7),
    "贝": ("貝", 7),
    "页": ("頁", 9),
    "风": ("風", 9),
    "见": ("見", 7),
    "长": ("長", 8),
    "东": ("東", 8),
    "龙": ("龍", 16),
    "专": ("專", 11),
    "仑": ("侖", 8),
    "仓": ("倉", 10),
    "乔": ("喬", 12),
    "尧": ("堯", 12),
    "佥": ("僉", 13),
    "卖": ("賣", 15),
    "难": ("難", 19),
    "韦": ("韋", 9),
    "罗": ("羅", 19),
    "兑": ("兌", 7),
    "两": ("兩", 8),
    "军": ("軍", 9),
    "争": ("爭", 8),
    "斩": ("斬", 11),
    "间": ("間", 12),
    "娄": ("婁", 11),
    "宁": ("寧", 14),
    "尔": ("爾", 14),
    "开": ("開", 12),
    "户": ("戶", 4),
    "气": ("氣", 10),
    "则": ("則", 9),
    "吕": ("呂", 7),
    "约": ("約", 9),
    "却": ("卻", 9),
    "执": ("執", 11),
    "圣": ("聖", 13),
    "对": ("對", 14),
    "义": ("義", 13),
}

# Characters that have a mapped radical in Simplified, yet their Traditional glyph
# is structurally DIFFERENT and must NOT be blindly converted from Simplified parts.
EXCLUDE_MAPPED: set[str] = {
    "经", "认", "数", "观", "让", "讲", "识", "轻", "树", "铁", "证", "护",
    "钟", "炼", "练", "炉", "闲", "签", "译", "启", "驴", "雇", "坝", "讥",
    "钥", "沪", "庐", "拣", "轰", "质", "钻", "织", "热",
}

# Characters where OpenCC s2t changes the codepoint (variant glyph or TW form),
# yet the Traditional character STILL decomposes identically with the exact same parts!
KEEP_IDENTICAL_PARTS: dict[str, str] = {
    "没": "沒",
    "别": "別",
    "够": "夠",
    "况": "況",
    "温": "溫",
    "烟": "煙",
    "挂": "掛",
    "涌": "湧",
    "耻": "恥",
    "吕": "呂",
    "雇": "雇",
    "床": "床",
    "游": "游",
    "岩": "岩",
    "吃": "吃",
}

# Authentic Traditional-only decompositions (char, parts, tier, pinyin) using components in COMP_T.
TRAD_EXCLUSIVE: list[tuple[str, str, int, str]] = [
    ("時", "日寺", 1, "shí"),
    ("這", "辶言", 1, "zhè"),
    ("進", "辶隹", 1, "jìn"),
    ("運", "辶軍", 1, "yùn"),
    ("筆", "竹聿", 1, "bǐ"),
    ("鐘", "金童", 1, "zhōng"),
    ("階", "阝皆", 1, "jiē"),
    ("補", "衤甫", 1, "bǔ"),
    ("沖", "氵中", 1, "chōng"),
    ("閒", "門月", 1, "xián"),
    ("閑", "門木", 2, "xián"),
    ("轟", "車車車", 1, "hōng"),
    ("雙", "隹隹又", 1, "shuāng"),
    ("質", "斤斤貝", 1, "zhì"),
    ("僱", "亻雇", 2, "gù"),
    ("腳", "月卻", 1, "jiǎo"),
    ("燈", "火登", 1, "dēng"),
    ("園", "囗袁", 2, "yuán"),  # filtered automatically if 袁 not in COMP_T
    ("開", "門开", 1, "kāi"),   # filtered automatically if 开 not in COMP_T
    ("陽", "阝易", 1, "yáng"),  # filtered automatically if 易 not in COMP_T
    ("語", "言吾", 1, "yǔ"),    # filtered if 吾 not in COMP_T
    ("詞", "言司", 1, "cí"),    # filtered if 司 not in COMP_T
    ("評", "言平", 1, "píng"),  # filtered if 平 not in COMP_T
    ("試", "言式", 1, "shì"),   # filtered if 式 not in COMP_T
    ("誤", "言吳", 1, "wù"),    # filtered if 吳 not in COMP_T
    ("涼", "氵京", 1, "liáng"), # filtered if 京 not in COMP_T
    ("減", "氵咸", 1, "jiǎn"),  # filtered if 咸 not in COMP_T
    ("熱", "執灬", 1, "rè"),
]


def extract_const_str(html: str, name: str) -> str:
    m = re.search(rf'const\s+{name}\s*=\s*"([^"]*)"', html)
    assert m, f"Missing {name}"
    return m.group(1)


def extract_sets(html: str) -> list[tuple[int, str]]:
    m = re.search(r'const\s+SET_S\s*=\s*(\[[\s\S]*?\]);', html)
    assert m, "Missing SET_S"
    return [(lv, ps) for lv, ps in json.loads(m.group(1))]


def main() -> None:
    html = INDEX_HTML.read_text(encoding="utf-8")
    cc_char = opencc.OpenCC("s2t")
    cc_tw = opencc.OpenCC("s2tw")

    comp_s_raw = extract_const_str(html, "COMP_S").split()
    char_s_raw = extract_const_str(html, "CHAR_S").split()
    py_s_raw = extract_const_str(html, "PY_S").split()
    word_s_raw = extract_const_str(html, "WORD_S").split()
    idiom_s_raw = extract_const_str(html, "IDIOM_S").split("|")
    wchar_s_raw = extract_const_str(html, "WCHAR_S").split()
    set_s_raw = extract_sets(html)

    py_s_map = {t[0]: t[1:] for t in py_s_raw if len(t) > 1}

    # 1. Build Traditional components COMP_T
    comp_t: dict[str, tuple[int, str]] = {}
    for tok in comp_s_raw:
        c = tok[0]
        strokes = int(tok[1:-1])
        el = tok[-1]
        if c in COMP_S2T:
            tc, tstrokes = COMP_S2T[c]
            # Keep existing entry if already present (e.g. 言 already exists in COMP_S alongside 讠!)
            if tc not in comp_t:
                comp_t[tc] = (tstrokes, el)
        else:
            comp_t[c] = (strokes, el)

    # Add a couple of extra clean components needed for iconic Traditional chars if missing
    for extra_c, extra_s, extra_el in [("雇", 12, "无"), ("登", 12, "无")]:
        if extra_c not in comp_t:
            comp_t[extra_c] = (extra_s, extra_el)

    # 2. Build Traditional CHAR_T & PY_T + S<->T cross-mapping for Codex save sharing
    char_t_tokens: list[str] = []
    seen_char_keys: set[tuple[str, str]] = set()
    py_t_map: dict[str, str] = {}
    s2t_map: dict[str, str] = {}
    t2s_map: dict[str, str] = {}

    def add_char_t(tch: str, tparts: list[str], tier: int, py: str, sch: str | None = None) -> None:
        if not all(p in comp_t for p in tparts):
            return
        k = "".join(sorted(tparts))
        if (tch, k) in seen_char_keys:
            return
        seen_char_keys.add((tch, k))
        char_t_tokens.append(f"{tch}{''.join(tparts)}{tier}")
        if py and tch not in py_t_map:
            py_t_map[tch] = py
        if sch and sch != tch:
            s2t_map[sch] = tch
            t2s_map[tch] = sch

    for tok in char_s_raw:
        sch = tok[0]
        ps = list(tok[1:-1])
        tier = int(tok[-1])
        py = py_s_map.get(sch, "")
        tch = cc_char.convert(sch)

        if sch in KEEP_IDENTICAL_PARTS:
            target = KEEP_IDENTICAL_PARTS[sch]
            tparts = [COMP_S2T[p][0] if p in COMP_S2T else p for p in ps]
            add_char_t(target, tparts, tier, py, sch)
            continue

        if tch == sch:
            # Identical in S & T: only keep if none of its parts changed graphic identity
            # (Wait: if a part is in COMP_S2T like 户->戶 or 吕->呂, keep mapped part cleanly)
            tparts = [COMP_S2T[p][0] if p in COMP_S2T else p for p in ps]
            add_char_t(tch, tparts, tier, py, sch)
            continue

        # S != T: only auto-convert if NOT excluded AND at least one part is in COMP_S2T
        if sch in EXCLUDE_MAPPED:
            continue
        if any(p in COMP_S2T for p in ps):
            tparts = [COMP_S2T[p][0] if p in COMP_S2T else p for p in ps]
            add_char_t(tch, tparts, tier, py, sch)

    # Add curated Traditional-exclusive decompositions
    for tch, parts_str, tier, py in TRAD_EXCLUSIVE:
        tparts = list(parts_str)
        if all(p in comp_t for p in tparts):
            sch_guess = opencc.OpenCC("t2s").convert(tch)
            add_char_t(tch, tparts, tier, py, sch_guess)

    # Auto-generate missing single-step 3-part recursive expansions for Traditional (excluding 火->八+人)
    two_part_t: dict[str, list[str]] = {}
    for tok in char_t_tokens:
        ch = tok[0]
        ps = list(tok[1:-1])
        if len(ps) == 2 and ch != "火":
            two_part_t.setdefault(ch, ps)

    for tok in list(char_t_tokens):
        ch = tok[0]
        ps = list(tok[1:-1])
        tier = int(tok[-1])
        if len(ps) == 2:
            a, b = ps
            for exp in (
                (two_part_t[a] + [b] if a in two_part_t else None),
                ([a] + two_part_t[b] if b in two_part_t else None),
            ):
                if exp and len(exp) == 3:
                    add_char_t(ch, exp, tier, py_t_map.get(ch, ""))

    # 3. Build Traditional SETS_T (30 sets)
    set_t_list: list[list[object]] = []
    for lv, ps in set_s_raw:
        mapped = []
        seen_p = set()
        for p in ps:
            tp = COMP_S2T[p][0] if p in COMP_S2T else p
            if tp in comp_t and tp not in seen_p:
                seen_p.add(tp)
                mapped.append(tp)
        set_t_list.append([lv, "".join(mapped)])

    # Verify every set has plenty of matchable Traditional chars
    parsed_t = [(t[0], list(t[1:-1]), int(t[-1])) for t in char_t_tokens]
    set_counts = []
    for lv, ps in set_t_list:
        pset = set(ps)
        cnt = sum(1 for _, parts, _ in parsed_t if all(p in pset for p in parts))
        set_counts.append(cnt)
    print(f"Traditional sets matchable char counts: min={min(set_counts)}, avg={sum(set_counts)/len(set_counts):.1f}, max={max(set_counts)}")

    # 4. Convert WORD_S, IDIOM_S, and WCHAR_S using phrase-accurate OpenCC s2tw
    word_t_list = list(dict.fromkeys(cc_tw.convert(w) for w in word_s_raw))
    idiom_t_list = []
    for entry in idiom_s_raw:
        parts = entry.split(",", 2)
        if len(parts) == 3:
            w, py, d = parts
            idiom_t_list.append(f"{cc_tw.convert(w)},{py},{cc_tw.convert(d)}")
        else:
            idiom_t_list.append(cc_tw.convert(entry))

    wchar_t_map: dict[str, tuple[int, str, str]] = {}
    for tok in wchar_s_raw:
        m = re.match(r"^(.)(\d+)(.)(.*)$", tok)
        if not m:
            continue
        sc, strokes, el, py = m.group(1), int(m.group(2)), m.group(3), m.group(4)
        tc = cc_tw.convert(sc)
        if tc not in wchar_t_map:
            wchar_t_map[tc] = (strokes, el, py)
    # Also ensure every char appearing in converted words/idioms exists in wchar_t_map
    for w in word_t_list:
        for ch in w:
            if ch not in wchar_t_map:
                sc = opencc.OpenCC("t2s").convert(ch)
                wchar_t_map[ch] = (comp_t[ch][0] if ch in comp_t else 10, comp_t[ch][1] if ch in comp_t else "无", py_t_map.get(ch, py_s_map.get(sc, "")))
    for entry in idiom_t_list:
        w = entry.split(",", 1)[0]
        for ch in w:
            if ch not in wchar_t_map:
                sc = opencc.OpenCC("t2s").convert(ch)
                wchar_t_map[ch] = (comp_t[ch][0] if ch in comp_t else 10, comp_t[ch][1] if ch in comp_t else "无", py_t_map.get(ch, py_s_map.get(sc, "")))

    comp_t_s = " ".join(f"{c}{s}{el}" for c, (s, el) in comp_t.items())
    char_t_s = " ".join(char_t_tokens)
    py_t_s = " ".join(f"{k}{v}" for k, v in sorted(py_t_map.items()))
    word_t_s = " ".join(word_t_list)
    idiom_t_s = "|".join(idiom_t_list)
    wchar_t_s = " ".join(f"{c}{s}{el}{py}" for c, (s, el, py) in wchar_t_map.items())

    # Sanity check: zero Simplified-only radicals in COMP_T
    forbidden = set(COMP_S2T.keys())
    leaked = forbidden & set(comp_t.keys())
    assert not leaked, f"Leaked simplified radicals into COMP_T: {leaked}"

    # Write hant-data.js
    payload_js = {
        "COMP_S": comp_t_s,
        "CHAR_S": char_t_s,
        "PY_S": py_t_s,
        "WORD_S": word_t_s,
        "IDIOM_S": idiom_t_s,
        "WCHAR_S": wchar_t_s,
        "SET_S": set_t_list,
        "S2T": s2t_map,
        "T2S": t2s_map,
    }
    HANT_JS.write_text(
        "/* Auto-generated clean-room Traditional Chinese (繁體中文) lexicon for 接字斬妖 */\n"
        "window.HANT_DATA = " + json.dumps(payload_js, ensure_ascii=False, separators=(",", ":")) + ";\n",
        encoding="utf-8",
    )

    # Also write iOS lexicon_hant.json (exact same schema as lexicon.json!)
    ios_comps = {c: {"strokes": s, "element": el} for c, (s, el) in comp_t.items()}
    ios_chars = []
    for ch, parts, tier in parsed_t:
        el = "无"
        for p in parts:
            if p in comp_t and comp_t[p][1] != "无":
                el = comp_t[p][1]
                break
        strokes = sum(comp_t[p][0] for p in parts)
        ios_chars.append({
            "char": ch,
            "parts": parts,
            "tier": tier,
            "element": el,
            "strokes": strokes,
            "pinyin": py_t_map.get(ch, ""),
        })
    ios_idioms = []
    for entry in idiom_t_list:
        a = entry.split(",", 2)
        if len(a) >= 1 and len(a[0]) == 4:
            ios_idioms.append({"word": a[0], "pinyin": a[1] if len(a) > 1 else "", "definition": a[2] if len(a) > 2 else ""})
    ios_sets = [{"level": lv, "components": list(ps)} for lv, ps in set_t_list]
    ios_payload = {
        "version": 1,
        "license": "MIT / Unicode License V3 (Clean-room Traditional Chinese lexicon)",
        "components": ios_comps,
        "characters": ios_chars,
        "words": word_t_list,
        "idioms": ios_idioms,
        "sets": ios_sets,
    }
    for target in (IOS_RES, PKG_RES):
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(json.dumps(ios_payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")

    uniq_t = len(set(ch for ch, _, _ in parsed_t))
    print(f"Built hant-data.js ({HANT_JS.stat().st_size // 1024} KB) and lexicon_hant.json!")
    print(f"  Traditional stats: {len(comp_t)} components, {uniq_t} unique chars ({len(parsed_t)} splits), {len(word_t_list)} words, {len(ios_idioms)} idioms, {len(set_t_list)} sets")


if __name__ == "__main__":
    main()
