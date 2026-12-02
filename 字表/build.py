# -*- coding: utf-8 -*-
"""生成游戏用的 COMP_S / CHAR_S / PY_S。
   拆字表：手写（authored.py），两道校验过。
   笔画·拼音·常用度：Unihan（Unicode License V3）。
   字频：jieba 词典（MIT）摊到字 + Unihan kHanyuPinlu。"""
import json, io, re, sys, collections
W = sys.argv[1]
U = json.load(io.open(W+"/unihan.json", encoding="utf-8"))
rows = json.load(io.open(W+"/ok2.json", encoding="utf-8"))
old = io.open(W+"/pin.bak.html", encoding="utf-8").read()   # 跟备份比，不跟已改过的文件比

# 旧表的五行映射是原创的（p6_elem.py 手写），留着用
OLDEL = {}
for t in re.search(r'const COMP_S="(.*?)";', old, re.S).group(1).split():
    OLDEL[t[0]] = t[-1]

# 新部件的五行。手写。
NEWEL = {}
def setel(e, s):
    for c in s.split(): NEWEL[c] = e
setel("水", "冫 氵 鱼 雨 酉 泉 川")
setel("火", "灬 火 日 赤 光")
setel("木", "竹 禾 艹 木 米 麦 生 青 束 果 叶")
setel("金", "钅 金 贝 刀 刂 戈 斤 矢 弓 矛 车 玉 王")
setel("土", "土 石 山 田 阝 厂 广 囗 瓦 皿 屋")
setel("心", "忄 心 思")
setel("言", "讠 言 口 舌 音 耳")
setel("视", "目 见 自 首 面 白")
setel("锐", "扌 手 攵 支 攴 爪")
setel("行", "彳 辶 足 走 止 疋 行 飞 羽 马 牛 犬 犭 虫 隹 鸟 舟 身 革")
setel("水", "每 甬 冬 泉 永 录 黾")
setel("火", "炎 昔 昌 旦 昏 昜 晏 焦 竟 曷 旨 音 晶")
setel("木", "本 朱 束 乔 相 果 查 林 森 荅 苗 莫 采 兰 东 考 某 李 杜")
setel("金", "佥 兑 刀 则 贝 戋 钱 针 玉 王 车 斤 戈 矢 弓 刂 匕")
setel("土", "圭 垂 里 甫 童 咅 境 曾 者 居 宿 屋 尧 山 石 田 由 厂 广 囗 匚 阝")
setel("心", "心 忄 思 恕 鬼 怪 慢")
setel("言", "讠 言 口 舌 音 耳 曰 咠 吾 吅 呙 召 吉 句 名 古")
setel("视", "目 见 自 首 面 白 直 真 睦")
setel("锐", "扌 手 攵 支 爪 斗 刀 斤")

def el(c):
    if c in OLDEL and OLDEL[c] != "无": return OLDEL[c]
    if c in NEWEL: return NEWEL[c]
    return OLDEL.get(c, "无")

EXTRA_ST = {"氵":3,"扌":3,"忄":3,"犭":3,"钅":5,"纟":3,"饣":3,"衤":5,"礻":4,"艹":3,
            "辶":3,"刂":2,"阝":2,"亻":2,"彳":3,"冖":2,"冫":2,"罒":5,"灬":4,"疒":5,
            "勹":2,"匚":2,"厶":2,"彡":3,"卩":2,"亍":3,"聿":6}
def st(c): return EXTRA_ST.get(c) or U.get(c, {}).get("st", 0)

# ---- 字频名次：先按通用规范汉字表级别分层，层内按语料频次 ----
def key(c):
    v = U.get(c, {})
    tier = v.get("tier", 0) or 4          # 一级 1 / 二级 2 / 三级 3 / 表外 4
    return (tier, -v.get("pinlu", 0), v.get("rank", 99999))
rows.sort(key=lambda r: key(r[0]))

# ---- 只保留有序对唯一的（游戏规则：A 在前 B 在后 才成字）----
PAIR, out = {}, []
for c, a, b in rows:
    k = a + b
    if k in PAIR: continue
    PAIR[k] = c
    out.append((c, a, b))

# ---- 部件池：出现在 >=2 个字里的留下，只出现 1 次的部件丢掉（当不成瓦片）----
cnt = collections.Counter()
for c, a, b in out: cnt[a] += 1; cnt[b] += 1
MIN = int(sys.argv[2]) if len(sys.argv)>2 else 2
# 只产一个字的部件本来要剪掉（它拉低密度），但如果那个字是天天见的，
# 剪了就等于游戏里根本拼不出「信 花 让 病 晚 忙 汽 速」这些字 —— 不值。
# 判断标准用通用规范汉字表一级 + 语料频次，不用表内名次（表内名次会随表变）。
def worth(x):
    return any(U.get(c, {}).get("tier") == 1 and U.get(c, {}).get("pinlu", 0) >= 300
               for c, a, b in out if x in (a, b))
keep = {x for x, n in cnt.items() if st(x) and (n >= MIN or worth(x))}
final = [(c, a, b) for c, a, b in out if a in keep and b in keep]
# 丢掉部件后重算一轮，避免只剩孤立部件
for _ in range(8):
    cnt = collections.Counter()
    for c, a, b in final: cnt[a] += 1; cnt[b] += 1
    keep = {x for x, n in cnt.items() if n >= MIN or worth(x)}
    final = [(c, a, b) for c, a, b in final if a in keep and b in keep]

comps = sorted(keep, key=lambda x: (st(x), x))
COMP_S = " ".join("%s%d%s" % (c, st(c), el(c)) for c in comps)
# tier 字段：1/2/3 —— 游戏里当生僻度用
def tr(c):
    t = U.get(c, {}).get("tier", 0)
    return 1 if t == 1 else 2 if t == 2 else 3
CHAR_S = " ".join("%s%s%s%d" % (c, a, b, tr(c)) for c, a, b in final)
PY_S = " ".join(c + U.get(c, {}).get("py", "") for c, a, b in sorted(final, key=lambda r: r[0]) if U.get(c, {}).get("py"))

io.open(W+"/COMP_S.txt","w",encoding="utf-8").write(COMP_S)
io.open(W+"/CHAR_S.txt","w",encoding="utf-8").write(CHAR_S)
io.open(W+"/PY_S.txt","w",encoding="utf-8").write(PY_S)

oldchars = set(t[0] for t in re.search(r'const CHAR_S="(.*?)";', old, re.S).group(1).split())
oldtwo = set(t[0] for t in re.search(r'const CHAR_S="(.*?)";', old, re.S).group(1).split() if len(t)-2==2)
new = set(c for c,a,b in final)
print("新表：%d 字 / %d 部件（全部是两部件，游戏 100%% 用得上）" % (len(final), len(comps)))
print("旧表：1010 字 / 102 部件，其中真能用的只有 579")
print()
t1 = sum(1 for c,a,b in final if U[c]["tier"] == 1)
print("新表里一级常用字 %d（%.0f%%）" % (t1, 100*t1/len(final)))
o1 = sum(1 for c in oldtwo if U.get(c,{}).get("tier") == 1)
print("旧表可用的 579 里一级常用字 %d（%.0f%%）" % (o1, 100*o1/len(oldtwo)))
print()
print("新增的常用字（旧表完全没有的一级字）：")
add = sorted([c for c,a,b in final if c not in oldchars and U[c]["tier"]==1], key=key)
print("".join(add[:150]))
print("共", len(add), "个")
print()
print("字节数 COMP_S %d / CHAR_S %d / PY_S %d  合计 %.1f KB" % (
    len(COMP_S.encode()), len(CHAR_S.encode()), len(PY_S.encode()),
    (len(COMP_S.encode())+len(CHAR_S.encode())+len(PY_S.encode()))/1024))
