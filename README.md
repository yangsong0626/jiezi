# 接字斩妖 Radical Strike

字妖浮在上头，把一个个偏旁往下掷。你在底下拖着砚台接，拼成一个真字，
这个字就化成兵器打上去。

**▶ 在线玩：** https://yangsong0626.github.io/jiezi/
（装到手机桌面：iOS 用「分享 → 添加到主屏幕」，安卓 Chrome 会自己弹提示）

一个 HTML 文件，无依赖、无构建、无后端。免安装，离线可玩。

---

## 三种玩法

粒度一级一级上去：

| 模式 | 掉的是 | 要做什么 |
|---|---|---|
| 单字 | 偏旁 | 接偏旁拼成字，字化成兵器打回去 |
| 词语 | 整字 | 字妖挂出一个词，限时接齐那两个字 |
| 成语 | 整字 | 挂出一句成语，限时接齐那四个字 |

```
氵 + 可 = 河    hé     水属性，克火
日 + 月 = 明    míng   火属性
钅 + 肖 = 销    xiāo   金属性，无视相克硬打
木 + 木 + 木 = 森  sēn   三格全用上，换一记重的
```

五个难度调的是生僻字比例，提示一级一级收走：蒙学 / 童试 / 乡试 / 会试 / 殿试。
生僻字伤害一点七倍。

## 字表是算出来的，不是手填的

1,010 个汉字、102 个部件，全部程序生成：

- **拆字** — 用 [CHISE IDS](https://github.com/cjkvi/cjkvi-ids) 的 88,937 条表意文字描述序列递归拆解，
  处理同构嵌套（⿰A⿰BC → A+B+C），每个字保留多种拆法按长度排序
- **分档** — 用 [jieba](https://github.com/fxsjy/jieba) 词典聚合出 12,010 字的真实语料字频，据此分常用 / 次常用 / 生僻三档
- **笔画** — 来自 [makemeahanzi](https://github.com/skishore/makemeahanzi)
- **选部件池** — 贪心最大覆盖 + 多样性惩罚，产出 30 套互不重样的部件集，每局随机抽一套
- **词与成语** — jieba 词频 + 词性过滤出 1,600 个二字词；
  [chinese-xinhua](https://github.com/pwxcoo/chinese-xinhua) 三万条成语里按词频取最眼熟的 520 条

所以难度曲线是量出来的，不是拍脑袋定的。生成管线不在这个仓库里。

## 本地跑

service worker 需要 HTTPS 或 localhost，`file://` 打开测不了 PWA：

```
python3 -m http.server 8731
```

然后开 http://localhost:8731/

## 文件

```
index.html               整个游戏
manifest.webmanifest     PWA
sw.js                    service worker（同源 network-first，字体 cache-first）
icon-*.png               图标
```

更新后记得把 `sw.js` 里的 `const C = "jiezi-v6"` 改个号，老缓存才会清。

## 授权

见 [NOTICE.md](NOTICE.md)。**本仓库暂未选定 license** —— 字表派生自 CHISE IDS，
而 CHISE 的数据是 GPL 授权的，这一条会影响整个作品可以怎么发布，需要先弄清楚。

## 开发工具

- **自动试玩**：`python tests/playtest.py`（先 `pip install playwright && python -m playwright install chromium`）。
  冒烟检查两个模式、截关键帧、机器人每档打 12 局，报告在 `tests/out/report.md`。
  每个 PR 和推到 main 时 GitHub Actions 会自动跑，报告贴在运行摘要页，截图在 Artifacts 里。
- **字体**：`fonts/` 里是只截了游戏用字的 Noto Serif SC（粗宋）和 Ma Shan Zheng（毛笔体）子集，离线也能显示。
  加了新字后用 `tools/build_fonts.py` 重新生成，用法写在脚本开头。
