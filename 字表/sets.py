# -*- coding: utf-8 -*-
"""给主游戏生成 30 套部件（5 个难度 × 6 套）。
   难度 = 这套里「不那么常用的字」占多少。
   档位按表内相对频次切，不按通用规范汉字表的绝对分级 ——
   新表本来就几乎全是常用字，用绝对分级会让五档全是 1%，阶梯就塌了。"""
import json, io, sys, random, collections
W = sys.argv[1]
random.seed(20261202)
U = json.load(io.open(W+"/unihan.json", encoding="utf-8"))
two  = io.open(W+"/CHAR_S.txt",  encoding="utf-8").read().split()
more = io.open(W+"/CHAR3_S.txt", encoding="utf-8").read().split()
comps = [t[0] for t in io.open(W+"/COMP_S.txt", encoding="utf-8").read().split()]

# CHAR_S 已经按频次排好序；档位就按名次切 40% / 35% / 25%
order = {t[0]: i for i, t in enumerate(two)}
N = len(two)
def band(c):
    i = order.get(c, N)
    return 1 if i < N*.40 else 2 if i < N*.75 else 3

CH = []
for t in two + more:
    c, p = t[0], list(t[1:-1])
    CH.append({"c": c, "p": p, "t": band(c)})

def stat(cs):
    ch = [o for o in CH if all(x in cs for x in o["p"])]
    if not ch: return 0, 0, 0
    rare = sum(1 for o in ch if o["t"] == 3) / len(ch)
    three = sum(1 for o in ch if len(o["p"]) >= 3) / len(ch)
    return len(ch), rare, three

byc = collections.defaultdict(list)
for o in CH:
    for x in set(o["p"]): byc[x].append(o)

# 学中文的人最先认的偏旁。原来的长法只按「能多凑几个字」挑部件，
# 于是 30 套反复挤在口木土日亻那十几个高产部件上，辶 竹 衤 饣 足 舌 耳 风 手 疒
# 这些一眼就认得的偏旁跨 30 套一次都不会掉下来。每套从其中一个还没覆盖到的起头。
COMMON = [x for x in "艹辶纟忄竹米石疒衤礻犭饣贝车页风雨耳足舌言火心手田目王钅马虫宀扌氵口木土日亻" if byc[x]]

# 繁体那一份（hant-data.js / lexicon_hant.json）是把这里的部件逐个转过去的，
# 而「讠」和「言」在繁体里都是「言」。一套里同时收这两个，转过去就会重复，
# 套子凭空少一个部件。生成时就不让它们同框。
MERGE = [{"讠", "言"}]

def grow(seed, size, aim, head=None):
    """从种子长出一套部件：每步加让「目标频段的字」涨得最多的那一个。
       难度不是硬掰生僻率 —— 低关偏着常用字长，高关偏着少见字长，
       生僻比例是长出来的结果，不是塞进去的指标。"""
    cs = set(seed)
    while len(cs) < size:
        base = [o for o in CH if all(y in cs for y in o["p"])]
        best, bs = None, -1
        # 每步重扫全表太慢（316 个部件 × 30 套）。只看「加了 x 之后才凑齐的字」：
        # 那必然是含 x 的字，其余部件已在池里。已凑齐的字数增量累加即可。
        for x in comps:
            if x in cs: continue
            if any(x in m and (cs & m) for m in MERGE): continue
            add = [o for o in byc[x] if all(y in cs or y == x for y in o["p"])]
            if not add and not base: continue
            ch = base + add
            if not ch: continue
            r = sum(1 for o in ch if o["t"] == 3) / len(ch)
            # 字数是主项，生僻率只是个乘法上的拉力 —— 这样既不会长出十几个字的
            # 空套子，五关的生僻率也能拉开，不至于头两关一模一样。
            # 光把常见偏旁塞进种子还不够：长着长着它就只剩一两个字能用，
            # 一局根本遇不上。给「用到种子偏旁的字」额外记 3 分，
            # 让这一套顺着它长（平均能组的字 4.9 → 10.7 个）。
            nh = sum(1 for o in ch if head and head in o["p"])
            # 拉力从 4 提到 6：种子换成常见偏旁之后，长出来的生僻率更容易飘，
            # 拉紧一点，五关的档位反而比原来更准（最大偏差 1.5% → 0.6%）。
            sc = (len(ch) + 3 * nh) * max(.05, 1 - 6 * abs(r - aim))
            if sc > bs: bs, best = sc, x
        if best is None: break
        cs.add(best)
    return sorted(cs)

#  关卡   这一关咬住的生僻率   部件池大小
LV = [(0, .10, 34), (1, .18, 36), (2, .26, 38), (3, .34, 40), (4, .44, 42)]
SETS = []
used = collections.Counter()   # 每个部件被多少套用过，起头时优先挑用得少的
for lv, aim, size in LV:
    for k in range(6):
        # 从「还没被哪套用到」的常见偏旁里挑一个起头，其余照旧贪心长出来。
        # 只给一个种子，剩下的让 grow 自己挑，字数才不会被硬塞的种子拖垮。
        h = random.sample(sorted(COMMON, key=lambda x: (used[x], random.random()))[:10], 1)[0]
        cs = grow([h], size, aim, h)
        for x in cs: used[x] += 1
        n, r, th = stat(set(cs))
        SETS.append((lv, "".join(cs), n, r, th))

print("难度  每套字数        生僻率            三件以上")
for lv in range(5):
    g = [s for s in SETS if s[0] == lv]
    ns = [x[2] for x in g]; rs = [x[3] for x in g]; ts = [x[4] for x in g]
    print("  %d   %3d–%-3d(均%3d)  %.0f%%–%.0f%%(均%.0f%%)   %.0f%%" % (
        lv, min(ns), max(ns), sum(ns)//len(ns),
        100*min(rs), 100*max(rs), 100*sum(rs)/len(rs), 100*sum(ts)/len(ts)))

out = "[" + ",".join('[%d,"%s"]' % (lv, ps) for lv, ps, _, _, _ in SETS) + "]"
io.open(W+"/SET_S.txt","w",encoding="utf-8").write(out)
# tier 重标后的 CHAR_S / CHAR3_S
io.open(W+"/CHAR_S2.txt","w",encoding="utf-8").write(
    " ".join(t[:-1] + str(band(t[0])) for t in two))
io.open(W+"/CHAR3_S2.txt","w",encoding="utf-8").write(
    " ".join(t[:-1] + str(band(t[0])) for t in more))
print("\nSET_S", len(out), "字节")
