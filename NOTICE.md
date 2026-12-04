# 第三方数据与字体

游戏里的字表分两部分：**拆字表是本项目手写的**，其余的派生自下面这些宽松许可的来源。

| 来源 | 用途 | 授权 |
|---|---|---|
| 本项目手写 | 字→部件 拆解表（1139 条两部件 + 325 条递归展开的三部件） | 随本项目 |
| [Unihan Database](https://www.unicode.org/charts/unihan.html) | 笔画数（kTotalStrokes）、拼音（kMandarin）、常用字分级（kTGH 通用规范汉字表）、语料频次（kHanyuPinlu） | **Unicode License V3**（MIT 式） |
| [CJKRadicals.txt](https://www.unicode.org/Public/16.0.0/ucd/CJKRadicals.txt) | 康熙部首字形，用于校验拆解 | **Unicode License V3** |
| [jieba](https://github.com/fxsjy/jieba) | 词频（摊到单字得字频）、词语表 | MIT |
| [chinese-xinhua](https://github.com/pwxcoo/chinese-xinhua) | 成语及释义 | MIT |
| [Ma Shan Zheng](https://fonts.google.com/specimen/Ma+Shan+Zheng) | 毛笔楷书字体（标题、印章） | SIL OFL 1.1；`fonts/` 里打包的是子集，许可证见 `fonts/OFL-MaShanZheng.txt` |
| [Noto Serif SC](https://fonts.google.com/noto/specimen/Noto+Serif+SC) | 正文与游戏字（粗宋） | SIL OFL 1.1；`fonts/` 里打包的是子集（字重 400–900），许可证见 `fonts/OFL-NotoSerifSC.txt` |

## 关于原先的 CHISE / GPL 问题（已解决）

此前 `index.html` 里的字→部件对照表是用 [CHISE IDS / cjkvi-ids](https://github.com/cjkvi/cjkvi-ids)
的数据跑出来的，属于派生数据，而多个镜像仓库注明其依 **GPLv2** 分发。
由于这张表随 `index.html` 发给每一个玩家，这会给后续的发行路径带上 GPL 义务。

**2026-12-02：整张拆字表已重写，不再派生自 CHISE 或任何 GPL 数据集。**
`makemeahanzi` 提供的笔画/拼音也一并换成了 Unihan。

重写后的表怎么保证是对的 —— 两道机械校验，每一条都要过：

1. **笔画守恒**：两个部件的笔画数相加，必须等于整字的笔画数（Unihan `kTotalStrokes`）。
   这一道抓出了 78 条错拆。
2. **部首归位**：整字的康熙部首，必须落在两个部件之一（`CJKRadicals.txt` 给字形）。
   17 条「对不上」的逐条人工复核后放行 —— 都是 Unihan 的部首归字跟实际落笔形体
   不一致：户/戶 简繁；行 香 火 支 音 食 辛 穴 自身就是部首，永远不可能「落在
   两部件之一」；主 的部首是「丶」；区 的围框 Unihan 归「匸」；夫 的部首是「大」，
   但字形就是二在上人在下。

笔画守恒抓不出「同笔画数的部件写混」（甫和甬都是 7 画，`桶 木甫` 照样能过），
这类只能靠人工看，已查过一遍。

三部件及以上的拆解不是另写的，是把这张两部件表再递归拆一层得到的
（想=相+心，相=木+目 → 想=木目心），所以同样不含外部数据。
