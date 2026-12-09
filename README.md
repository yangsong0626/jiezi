# 接字斩妖 · Radical Strike

> Catch falling Chinese radicals on a sliding inkstone, forge authentic Hanzi into Five-Element weapons, and shatter the ink demon's shield.

字妖浮在上头，把一个个偏旁往下掷。你在底下拖着砚台接，拼成一个真字，这个字就化成兵器打上去。

**▶ 在线玩 / Play Now：** https://yangsong0626.github.io/jiezi/  
**🀄 姊妹作（活字消消乐）：** [仓颉 · Cangjie](https://yangsong0626.github.io/cangjie/)（独立仓库：[yangsong0626/cangjie](https://github.com/yangsong0626/cangjie)）  
**🔒 隐私政策 / Privacy Policy：** https://yangsong0626.github.io/jiezi/privacy.html  
（装到手机桌面：iOS Safari 用「分享 → 添加到主屏幕」，安卓 Chrome 会自动弹出安装提示；零追踪、离线可玩）

---

## 核心特色

- **三种玩法，粒度逐级递增**：
  | 模式 | 掉的是 | 要做什么 |
  |---|---|---|
  | **单字** | 偏旁 | 接偏旁拼成真字，字化成五行兵器打回去 |
  | **词语** | 整字 | 字妖挂出一个词，限时接齐那两个字 |
  | **成语** | 整字 | 挂出一句成语，限时接齐那四个字 |
- **今日文试（Daily Challenge）**：全球同日确定性种子，每日一套固定部件池，记录连胜天数，支持一键复制 emoji 战报分享。
- **五行相克与生僻字暴击**：木克土、土克水、水克火、火克金、金克木；五个难度（蒙学 / 童试 / 乡试 / 会试 / 殿试）按真实字频动态调参，生僻字伤害 1.7×。
- **简 / 繁一键切换（正体/繁体中文完整支持）**：内置 1,168 个经校验的正体汉字（1,526 条拆解，如 `時=日+寺`、`進=辶+隹`、`這=辶+言`、`筆=竹+聿`、`鐘=金+童`、`轟=車+車+車`）、1,600 个繁体词与 520 条繁体成语；自动识别 `zh-TW`/`zh-HK` 系统语言，同步切换 `Noto Serif TC` 字体与 `zh-TW` 语音朗读，简繁字卷收集进度跨模式互通。
- **感官打磨**：中国五声音阶（宫商角徵羽）古琴泛音连击合成器、暴击 52ms 顿帧（Hitstop）、触觉反馈（Web Vibration + iOS Core Haptics 桥接）、系统跟随 / 宣纸亮色 / 乌金墨夜主题切换。
- **可交互朱砂字卷（Codex）**：点击已点亮的汉字弹出朱砂印章卡，查看拼音、笔画、拆字部件、词条绝技、锻造次数，支持一键 `念字` 发音。

```text
氵 + 可 = 河    hé     水属性，克火
日 + 月 = 明    míng   火属性
钅 + 肖 = 销    xiāo   金属性，无视相克硬打
木 + 木 + 木 = 森  sēn   三格全用上，换一记重的
```

---

## 洁净室字表：算法校验，非拍脑袋拼凑

**1,323 个独立汉字（1,717 条两/三/四部件拆解）、316 个部件、1,600 个二字词、520 条成语、30 套均衡部件池**，全部基于宽松许可数据源构建（无任何 GPL 数据），并支持「精确优先 + 同源偏旁宽容匹配」（如 `人/亻`、`刀/刂`、`口/囗`、`心/忄`、`手/扌`、`言/讠`、`示/礻`）：

- **拆字表（原创手写 + 双重机械校验）** — 1,139 条两部件 + 325 条递归展开三部件，逐条通过 Unihan `kTotalStrokes` **笔画守恒** 与 `CJKRadicals.txt` **康熙部首归位** 双校验。
- **笔画、拼音与分级** — 来自 [Unicode Unihan Database](https://www.unicode.org/charts/unihan.html)（Unicode License V3）。
- **字频、词语与成语** — 来自 [jieba](https://github.com/fxsjy/jieba)（MIT）与 [chinese-xinhua](https://github.com/pwxcoo/chinese-xinhua)（MIT）。
- **部件池规划** — 贪心最大覆盖 + 多样性惩罚，产出 30 套互不重样的部件集，每局或每日抽取。

详细数据来源与校验记录见 [NOTICE.md](NOTICE.md)。

---

## 原生 iOS 工程（SwiftUI + SpriteKit）

仓库内置完整的原生 iOS 工程（`ios/`），与 Web 版共享同一份无 GPL 的 `lexicon.json`（1,464 字），针对 App Store 体验原生构建：

- **技术栈**：SwiftUI（标题、宣纸/乌金双主题、朱砂字卷印章卡）+ SpriteKit（120Hz 砚台物理与笔墨粒子）+ Core Haptics（CHHapticPattern 轻/重/顿帧触感）+ AVFoundation（实时五声音阶波形合成 + 汉语朗读）+ GameKit（Game Center 每日/难度速通榜）+ `NSUbiquitousKeyValueStore`（零后端 iCloud 同步）。
- **工程生成**：安装 Xcode 16+ 与 XcodeGen 后即可一键打开：

```bash
brew install xcodegen
cd ios && xcodegen generate
open RadicalStrike.xcodeproj
```

- **App Store 上架指南**：完整的签名、隐私问卷、Game Center 排行榜 ID、全球/国区策略与 Apple 编辑团队自荐模板见 [ios/APP_STORE_CHECKLIST.md](ios/APP_STORE_CHECKLIST.md)。

---

## 本地运行（Web / PWA）

Service Worker 需要 HTTPS 或 `localhost`（`file://` 无法测试 PWA）：

```bash
python3 -m http.server 8731
```

然后打开 http://localhost:8731/

---

## 仓库结构

```text
index.html                 单文件 Web/PWA 游戏（宣纸/乌金双主题、简繁一键切换、今日文试、朱砂字卷、五声音阶）
hant-data.js               洁净室正体/繁体中文双字库与词/成语数据（由 ios/scripts/build_traditional.py 生成）
privacy.html               中英双语 App Store 隐私政策（Zero Data Collected）
manifest.webmanifest       PWA 清单
sw.js                      Service Worker（同源 network-first，字体 cache-first）
icon-*.png                 PWA 图标
NOTICE.md                  第三方数据来源与洁净室校验说明
LICENSE                    MIT 开源协议
ios/
  Package.swift            RadicalStrikeCore 纯 Swift 逻辑包 + 单元测试
  project.yml              XcodeGen iOS App 工程配置（iOS 17+）
  APP_STORE_CHECKLIST.md   App Store 上架与编辑推荐操作手册
  scripts/export_lexicon.py 从 index.html 同步导出 ios/Resources/lexicon.json
  Sources/RadicalStrikeCore/ 五行、词库匹配、战斗数值、每日种子、核心状态机
  Sources/RadicalStrikeApp/  SwiftUI + SpriteKit + CoreHaptics + AVFoundation + GameKit
  Resources/               lexicon.json、1024px 不透明 AppIcon、iCloud entitlements
```

更新 Web 资源后记得递增 `sw.js` 中的缓存版本号（当前为 `jiezi-v10`）以刷新旧缓存。

---

## 授权 / License

本项目代码与原创拆解表采用 **[MIT License](LICENSE)** 开源；第三方数据与字体遵循 Unicode License V3 / MIT / SIL OFL 1.1，详见 [NOTICE.md](NOTICE.md)。
