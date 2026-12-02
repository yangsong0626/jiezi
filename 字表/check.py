# -*- coding: utf-8 -*-
import json, io, re, sys, collections
W = sys.argv[1]
U = json.load(io.open(W+"/unihan.json", encoding="utf-8"))
src = io.open(W+"/authored.py", encoding="utf-8").read()
body = src.split("PAIRS = r\"\"\"")[1].split("\"\"\"")[0]

rows, seen = [], {}
for line in body.split("\n"):
    line = line.split("#")[0].strip()
    if not line: continue
    for m in re.finditer(r"([一-鿿])\s+([一-鿿])([一-鿿])", line):
        c, a, b = m.group(1), m.group(2), m.group(3)
        if c in seen:
            if seen[c] != (a,b): rows.append(("DUP-CONFLICT", c, a, b, seen[c]))
            continue
        seen[c] = (a,b); rows.append(("", c, a, b, None))

def st(ch):
    # 部件本身的笔画。Unihan 有就用，个别构件形体 Unihan 里查不到，手工补。
    EXTRA = {"氵":3,"扌":3,"忄":3,"犭":3,"钅":5,"纟":3,"饣":3,"衤":5,"礻":4,"艹":3,
             "辶":3,"刂":2,"阝":2,"亻":2,"彳":3,"冖":2,"冫":2,"罒":5,"灬":4,"疒":5,
             "勹":2,"匚":2,"厶":2,"兴":6,"彡":3,"卩":2,"㝵":11,"亍":3,"聿":6,"吅":6}
    if ch in EXTRA: return EXTRA[ch]
    return U.get(ch, {}).get("st", 0)

bad, good, unk = [], [], []
for tag, c, a, b, prev in rows:
    if tag:
        bad.append(("重复且不一致", c, a+b, str(prev))); continue
    sc = U.get(c, {}).get("st", 0)
    sa, sb = st(a), st(b)
    if not sc: unk.append((c, a+b, "整字不在 Unihan")); continue
    if not sa or not sb: unk.append((c, a+b, "部件查不到笔画")); continue
    if sa + sb != sc:
        bad.append(("笔画不合", c, a+b, "%d+%d=%d 应为 %d" % (sa, sb, sa+sb, sc)))
    else:
        good.append((c, a, b))

print("通过笔画校验 %d 条 / 可疑 %d 条 / 查不到 %d 条" % (len(good), len(bad), len(unk)))
print()
print("=== 笔画不合（我写错了，要改）===")
for t, c, p, why in bad: print(" ", c, p, why)
print()
print("=== 查不到 ===")
for c, p, why in unk: print(" ", c, p, why)
json.dump([list(g) for g in good], io.open(W+"/good.json","w",encoding="utf-8"), ensure_ascii=False)
