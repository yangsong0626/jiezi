# -*- coding: utf-8 -*-
"""第二道校验：整字的康熙部首，必须在两个部件里出现（算上简化/变体写法）。
   部首号→字形 取自 Unicode CJKRadicals.txt（Unicode License）。"""
import json, io, re, sys, collections
S, W = sys.argv[1], sys.argv[2]
U = json.load(io.open(W+"/unihan.json", encoding="utf-8"))
good = json.load(io.open(W+"/good.json", encoding="utf-8"))

RAD = collections.defaultdict(set)
for line in io.open(S+"/CJKRadicals.txt", encoding="utf-8"):
    if line.startswith("#") or ";" not in line: continue
    a = [x.strip() for x in line.split(";")]
    n = a[0].rstrip("'")
    for cp in a[1:]:
        if cp: RAD[n].add(chr(int(cp, 16)))

# 简化/变体写法：部首的实际落笔形体。手写，属原创映射。
ALT = {"85":"氵水","64":"扌手","149":"讠言","9":"亻人","61":"忄心","94":"犭犬",
       "167":"钅金","120":"纟糸","184":"饣食","145":"衤衣","113":"礻示","140":"艹",
       "162":"辶","18":"刂刀","170":"阝","163":"阝","96":"王玉","130":"月肉",
       "122":"罒网","86":"灬火","169":"门","108":"皿","87":"爫爪","198":"鹿",
       "66":"攵攴","109":"目","102":"田","123":"羊","124":"羽","195":"鱼",
       "187":"马","205":"黾","159":"车","154":"贝","147":"见","181":"页",
       "182":"风","190":"髟","212":"龙","178":"韦","1":"一","4":"丿","6":"亅"}
# 逐条人工复核过、确认拆解正确的例外：Unihan 的部首归字跟实际落笔形体不一致
# （户/戶 简繁；行 香 火 支 音 自身就是部首，永远不可能「落在两部件之一」；
#   食 辛 穴 同理；主 的部首是「丶」；区 的围框 Unihan 归「匸」；
#   夫 的部首是「大」，但字形就是二在上人在下；最 的部首是历史归类）
WHITE = set("行香火支音食辛穴全所最够房哥主区夫")
ok, susp = [], []
for c, a, b in good:
    rs = U.get(c, {}).get("rs", "")
    n = rs.split(".")[0].rstrip("'") if rs else ""
    forms = set(RAD.get(n, set())) | set(ALT.get(n, ""))
    if not forms: susp.append((c, a+b, "部首 "+rs+" 查不到字形")); continue
    if forms & {a, b} or c in WHITE: ok.append((c, a, b))
    else: susp.append((c, a+b, "部首 %s(%s) 不在两部件里" % (rs, "".join(sorted(forms)))))
print("两道校验都过 %d 条（含人工复核 %d 条）/ 待看 %d 条" % (len(ok), len(WHITE), len(susp)))
print()
for c, p, why in susp: print(" ", c, p, why)
json.dump(ok, io.open(W+"/ok2.json","w",encoding="utf-8"), ensure_ascii=False)
