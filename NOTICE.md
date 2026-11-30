# 第三方数据与字体

游戏里的字表不是原创数据，是从下面这些来源程序化派生出来的。
各自的授权条款见其项目主页。

| 来源 | 用途 | 授权 |
|---|---|---|
| [CHISE IDS / cjkvi-ids](https://github.com/cjkvi/cjkvi-ids) | 汉字部件拆解（88,937 条 IDS） | **GPLv2**（见下） |
| [makemeahanzi](https://github.com/skishore/makemeahanzi) | 笔画数、部首、拼音 | 代码 MIT；字形数据另有条款 |
| [jieba](https://github.com/fxsjy/jieba) | 词频、词性，用于分档和选词 | MIT |
| [chinese-xinhua](https://github.com/pwxcoo/chinese-xinhua) | 成语及释义 | MIT |
| [Ma Shan Zheng](https://fonts.google.com/specimen/Ma+Shan+Zheng) | 毛笔楷书字体 | SIL OFL 1.1（运行时从 Google Fonts 加载，未打包） |
| [Noto Serif SC](https://fonts.google.com/noto/specimen/Noto+Serif+SC) | 正文字体 | SIL OFL 1.1（同上） |

## 关于 CHISE 的 GPL

`index.html` 里的字→部件对照表是用 CHISE IDS 数据跑出来的，属于**派生数据**。
多个镜像仓库都注明其数据依 **GPLv2** 分发
（[cjkvi-ids](https://github.com/cjkvi/cjkvi-ids)、[osfans/chise-ids](https://github.com/osfans/chise-ids)）。
如果这个理解成立，那么分发这张表就要带上 GPL 的义务——而且这跟仓库是公开还是私有无关，
因为表本身是随 `index.html` 发给每一个玩家的。

这件事对后续发布路径有实际影响（尤其是想上 Steam 卖的话），
需要在选 license 之前弄清楚，必要时咨询专业意见。以上不构成法律意见。

可能的方向：
1. 接受 GPL 并以 GPL 发布（GPL 软件在 Steam 上照样可以卖）
2. 换一个授权更宽松的拆字数据源，或自己重做这张表
3. 咨询律师
