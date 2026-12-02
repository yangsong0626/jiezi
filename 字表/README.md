# 字表是怎么来的

`index.html` 和 `pin/index.html` 里那几行长字符串不是手敲进去的，是这套脚本生成的。
**拆字表本身是手写的**（`authored.py`），其余字段取自宽松许可的公开数据。
授权情况见上一级的 `NOTICE.md`。

## 跑一遍

```
mkdir -p src && cd src
curl -O https://www.unicode.org/Public/16.0.0/ucd/Unihan.zip && unzip -o Unihan.zip
curl -O https://www.unicode.org/Public/16.0.0/ucd/CJKRadicals.txt
curl -o jieba_dict.txt https://raw.githubusercontent.com/fxsjy/jieba/master/jieba/dict.txt
cd ..
python3 extract.py src .          # 抽出笔画/拼音/常用度/字频 → unihan.json
python3 check.py  .               # 校验一：笔画守恒
python3 check2.py src .           # 校验二：部首归位
python3 build.py  . 2             # → COMP_S / CHAR_S / PY_S
python3 expand.py .               # → CHAR3_S（递归展开的三部件，给主游戏）
python3 sets.py   .               # → SET_S（主游戏 30 套部件）
python3 wchar.py  .               # → WCHAR_S（词语游戏用字）
```

## 各个文件

| 文件 | 干什么 |
|---|---|
| `authored.py` | **手写的拆字表。** 按左部件分族列，`字 部件1部件2` 一条 |
| `extract.py` | 从 Unihan + jieba 抽出笔画、拼音、通用规范汉字表分级、字频 |
| `check.py` | 校验一：两部件笔画相加必须等于整字 |
| `check2.py` | 校验二：整字的康熙部首必须落在两部件之一。例外列在 `WHITE` 里，逐条复核过 |
| `build.py` | 排名次、剪掉只用一两次的部件、输出三行长字符串 |
| `expand.py` | 把两部件表再递归拆一层，得到三部件拆解（主游戏砚台放得下三格） |
| `sets.py` | 主游戏的 30 套部件。难度 = 这套里不常用字的占比，按 10/18/26/34/44% 咬 |
| `wchar.py` | 词语/成语游戏用到的每个字的笔画·五行·拼音 |

## 改表以后

两道校验都要跑，一条都不能漏。笔画守恒抓不出同笔画数的部件写混
（甫和甬都是 7 画），那种只能自己看。
