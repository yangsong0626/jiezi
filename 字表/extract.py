import sys, io, json, re, collections
src, out = sys.argv[1], sys.argv[2]
def cp(s): return chr(int(s[2:],16))

D = collections.defaultdict(dict)
def load(fn, fields):
    for line in io.open(src+"/"+fn, encoding="utf-8"):
        if line.startswith("#") or not line.strip(): continue
        a = line.rstrip("\n").split("\t")
        if len(a) < 3 or a[1] not in fields: continue
        D[cp(a[0])][a[1]] = a[2]

load("Unihan_Readings.txt", {"kMandarin","kDefinition","kHanyuPinlu"})
load("Unihan_IRGSources.txt", {"kRSUnicode","kTotalStrokes"})
load("Unihan_OtherMappings.txt", {"kTGH"})

# jieba 词典（MIT）：把词频摊到字上，得到字频
cf = collections.Counter()
for line in io.open(src+"/jieba_dict.txt", encoding="utf-8"):
    a = line.split()
    if len(a) < 2: continue
    try: f = int(a[1])
    except: continue
    for ch in a[0]:
        if '一' <= ch <= '鿿': cf[ch] += f

rank = {c:i for i,(c,_) in enumerate(cf.most_common())}

res = {}
for c, d in D.items():
    if not ('一' <= c <= '鿿'): continue
    tgh = d.get("kTGH","")
    m = re.match(r"\d+:(\d+)", tgh) if tgh else None
    idx = int(m.group(1)) if m else 0
    res[c] = {
        "py": d.get("kMandarin","").split()[0] if d.get("kMandarin") else "",
        "st": int(d["kTotalStrokes"].split()[0]) if "kTotalStrokes" in d else 0,
        "rs": d.get("kRSUnicode","").split()[0] if "kRSUnicode" in d else "",
        "tgh": idx,                                   # 通用规范汉字表序号 1..8105
        "tier": 0 if not idx else (1 if idx<=3500 else 2 if idx<=6500 else 3),
        "pinlu": int(re.search(r"\((\d+)\)", d["kHanyuPinlu"]).group(1)) if d.get("kHanyuPinlu") and re.search(r"\((\d+)\)", d["kHanyuPinlu"]) else 0,
        "freq": cf.get(c,0),
        "rank": rank.get(c, 99999),
        "def": d.get("kDefinition",""),
    }
json.dump(res, io.open(out,"w",encoding="utf-8"), ensure_ascii=False)
print("字数", len(res))
t1=[c for c,v in res.items() if v["tier"]==1]
print("通用规范汉字表 一级(常用3500)", len(t1), " 二级", sum(1 for v in res.values() if v["tier"]==2), " 三级", sum(1 for v in res.values() if v["tier"]==3))
print("有拼音", sum(1 for v in res.values() if v["py"]), " 有笔画", sum(1 for v in res.values() if v["st"]))
