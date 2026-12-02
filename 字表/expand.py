# -*- coding: utf-8 -*-
"""从自己写的两部件表递归展开出三/四部件拆解，给主游戏用。
   不引入任何外部数据 —— 纯粹是「把一个部件再拆一层」。
   仓颉只认两部件的条目，这些长条目它自己会跳过。"""
import json, io, sys, collections
W = sys.argv[1]
U = json.load(io.open(W+"/unihan.json", encoding="utf-8"))
rows = json.load(io.open(W+"/ok2.json", encoding="utf-8"))
comps = [t[0] for t in io.open(W+"/COMP_S.txt", encoding="utf-8").read().split()]
pool = set(comps)
two = {c: (a, b) for c, a, b in rows if a in pool and b in pool}
final2 = [l for l in io.open(W+"/CHAR_S.txt", encoding="utf-8").read().split()]
keep2 = {t[0] for t in final2}

def expand(c, depth=0):
    """把 c 拆到不能再拆为止，但只拆池内部件，且最多 4 件"""
    if c not in two or depth > 2: return [c]
    a, b = two[c]
    out = expand(a, depth+1) + expand(b, depth+1)
    return out if len(out) <= 4 else [c]

extra, seen = [], set()
for t in final2:
    c = t[0]
    parts = expand(c)
    if len(parts) < 3: continue                      # 拆不长，没新东西
    if any(p not in pool for p in parts): continue
    # 笔画必须还对得上（展开是保守的，但校验一遍不亏）
    EXTRA = {"氵":3,"扌":3,"忄":3,"犭":3,"钅":5,"纟":3,"饣":3,"衤":5,"礻":4,"艹":3,
             "辶":3,"刂":2,"阝":2,"亻":2,"彳":3,"冖":2,"冫":2,"罒":5,"灬":4,"疒":5,
             "勹":2,"匚":2,"厶":2,"彡":3,"卩":2}
    st = lambda x: EXTRA.get(x) or U.get(x, {}).get("st", 0)
    if sum(st(p) for p in parts) != U[c]["st"]: continue
    k = c + "".join(parts)
    if k in seen: continue
    seen.add(k)
    tier = U[c]["tier"]
    extra.append("%s%s%d" % (c, "".join(parts), 1 if tier==1 else 2 if tier==2 else 3))

io.open(W+"/CHAR3_S.txt","w",encoding="utf-8").write(" ".join(extra))
print("展开出 %d 条三件以上的拆解" % len(extra))
print("长度分布：", dict(collections.Counter(len(e)-2 for e in extra)))
print("例：", " ".join(extra[:16]))
