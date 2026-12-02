# -*- coding: utf-8 -*-
"""重建 WCHAR_S：词语/成语游戏用到的每个字的 笔画·五行·拼音。
   笔画和拼音取自 Unihan（Unicode License）；五行是本项目自己的归类。"""
import json, io, re, sys
W = sys.argv[1]
U = json.load(io.open(W+"/unihan.json", encoding="utf-8"))
main = io.open("../index.html", encoding="utf-8").read()   # 词语表和成语表从主游戏里取
WORD_S  = re.search(r'const WORD_S="([^"]*)"',  main).group(1)
IDIOM_S = re.search(r'const IDIOM_S="([^"]*)"', main).group(1)
COMP = {}
for t in io.open(W+"/COMP_S.txt", encoding="utf-8").read().split():
    COMP[t[0]] = t[-1]
two = {t[0]: list(t[1:-1]) for t in io.open(W+"/CHAR_S.txt", encoding="utf-8").read().split()}

# 部首号 -> 五行，给不在拆字表里的字兜底。手写。
RADEL = {85:"水",86:"火",75:"木",167:"金",32:"土",61:"心",149:"水",109:"木",
         64:"金",104:"心",94:"木",162:"土",170:"土",72:"火",74:"水",120:"木",
         140:"木",118:"木",119:"木",96:"金",115:"木",112:"土",102:"土",
         18:"金",19:"金",62:"金",69:"金",159:"土",154:"金",187:"木",142:"木",
         30:"水",128:"视",109:"视",147:"木",9:"无",60:"土",157:"土"}
chars = set()
for ch in WORD_S + IDIOM_S.replace("|", " "):
    if '一' <= ch <= '鿿': chars.add(ch)
out = []
for c in sorted(chars):
    v = U.get(c)
    if not v or not v.get("st") or not v.get("py"): continue
    if c in two:
        el = next((COMP[x] for x in two[c] if COMP.get(x, "无") != "无"), "无")
    else:
        try: el = RADEL.get(int(v["rs"].split(".")[0].rstrip("'")), "无")
        except Exception: el = "无"
    out.append("%s%d%s%s" % (c, v["st"], el, v["py"]))
io.open(W+"/WCHAR_S.txt","w",encoding="utf-8").write(" ".join(out))
old = len(re.search(r'const WCHAR_S="([^"]*)"', main).group(1).split())
print("WCHAR_S 重建 %d 条（旧 %d 条）" % (len(out), old))
