# 接字斩妖 · Radical Strike — App Store 上架清单

本文档记录将 `ios/` 原生 SwiftUI + SpriteKit 工程打包、测试并提交至 Apple App Store 的完整流程。

---

## 0. 合规与版权状态（已确认就绪）

- **代码许可**：MIT License（见仓库根目录 `LICENSE`）
- **字表与拆解数据**：2026-12-02 已完成无 GPL 洁净室重写（见 `NOTICE.md`）
  - 拆解表：1,139 条两部件 + 325 条递归三部件，本项目原创手写，经 Unihan 笔画守恒 + 康熙部首双校验
  - 笔画 / 拼音 / 分级：Unicode Unihan & `CJKRadicals.txt`（Unicode License V3）
  - 词表 / 成语：`jieba`（MIT）、`chinese-xinhua`（MIT）
- **零第三方追踪**：无广告 SDK、无统计埋点、无账号注册、无网络传输，完全符合 Apple App Privacy **Data Not Collected（不收集数据）**。
- **App Icon**：已生成 1024×1024 **不透明 RGB（无 Alpha 通道）** 图标：`ios/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`。

---

## 1. 本地生成 Xcode 工程并运行

需要一台安装 **Xcode 16+**（完整版，非仅 Command Line Tools）的 Mac：

```bash
# 1) 如更新了 index.html 里的字表，可重新导出 lexicon.json
python3 ios/scripts/export_lexicon.py

# 2) 用 XcodeGen 生成 RadicalStrike.xcodeproj
brew install xcodegen
cd ios
xcodegen generate

# 3) 打开工程
open RadicalStrike.xcodeproj
```

在 Xcode 中完成以下 3 项配置：

1. **Signing & Capabilities**：选择你的 Apple Developer Team；若你拥有自定义域名，可将 Bundle ID 从 `io.github.yangsong0626.jiezi` 改为你的反向域名（例如 `com.yourname.radicalstrike`）。
2. 添加 Capability：**Game Center** + **iCloud（勾选 Key-value storage）**（工程已附带 `Resources/RadicalStrike.entitlements`）。
3. 运行 `⌘U` 执行 `RadicalStrikeCoreTests` 单元测试，随后在 iPhone 16 Pro / iPad 模拟器或真机上运行验证触感、五声音阶音效与 120Hz 粒子。

---

## 2. App Store Connect 配置清单

### 基本信息
- **App 名称（简体中文）**：`接字斩妖 - 汉字偏旁五行战`（30 字符内）
- **副标题（简体中文）**：`宣纸朱砂・拆字拼字动作解谜`
- **App Name (English)**：`Radical Strike: Hanzi Forge`
- **Subtitle (English)**：`Catch Radicals, Forge Chinese`
- **主分类 / 次分类**：Games → Word（文字游戏）/ Education（教育）
- **年龄分级**：`4+`（无暴力血腥、无网络聊天、无内购随机抽卡）
- **加密合规**：已在 `Info.plist` 设置 `ITSAppUsesNonExemptEncryption = false`

### 隐私与支持链接（已托管于 GitHub Pages）
- **Privacy Policy URL**：`https://yangsong0626.github.io/jiezi/privacy.html`
- **Support URL**：`https://github.com/yangsong0626/jiezi/issues`
- **Marketing URL**：`https://yangsong0626.github.io/jiezi/`
- **App Privacy 问卷**：选择 **No, we do not collect data from this app**（不收集任何用户数据）。

### Game Center 排行榜 ID（需与 `GameCenterManager.swift` 一致）
在 App Store Connect → Services → Game Center 中创建以下排行榜（排序方式均为 **Low to High / 用时越短越好**，格式 `Elapsed Time - Seconds`）：

| Leaderboard ID | 名称 | 说明 |
|---|---|---|
| `radical_strike.daily` | 今日文试 · Daily Challenge | 每日统一种子速通榜 |
| `radical_strike.level_0` | 蒙学速通 | Level 0 最佳用时 |
| `radical_strike.level_1` | 童试速通 | Level 1 最佳用时 |
| `radical_strike.level_2` | 乡试速通 | Level 2 最佳用时 |
| `radical_strike.level_3` | 会试速通 | Level 3 最佳用时 |
| `radical_strike.level_4` | 殿试速通 | Level 4 最佳用时 |

---

## 3. 发行地区与定价策略（重要）

### 方案 A（推荐快速首发）：全球 170+ 国家/地区（不含中国大陆）
- **无需版号、无需 ICP 备案**，个人 Apple Developer 账号（\$99/年）即可上架。
- 覆盖港澳台、新加坡、日本、欧美海外华人与中文学习者群体。
- 推荐定价：**免费下载**（或一次性买断 **\$1.99 / \$2.99**，无广告无订阅，更受 Apple 编辑团队青睐）。

### 方案 B：若后续计划上线中国大陆区
- 中国大陆 App Store 的 **Games（游戏）** 分类若含付费/内购，需提供国家新闻出版署颁发的 **游戏版号（ISBN）**；同时需完成工信部 **App ICP 备案**。
- 常见独立开发者合规路径：先以 **全球区** 发布积累口碑与编辑推荐，或在中国大陆区评估以 **Education（教育 - 汉字学习工具）** 分类、纯免费无内购方式合规备案。

---

## 4. 审核与 TestFlight 提交流程

1. Xcode 选择 `Any iOS Device (arm64)` → `Product` → `Archive` → `Distribute App` → `App Store Connect`。
2. 先发 **TestFlight 内部测试**，真机核对：
   - 离线飞行模式下游戏、TTS 念字、字卷收藏全部正常；
   - 切换系统浅色/深色模式（宣纸日间 / 乌金墨夜）文字对比度清晰；
   - 静音拨片打开时音效遵循 `AVAudioSession` `.ambient` 自动静音；
   - iPad 横竖屏布局不裁切砚台与操作区；
   - VoiceOver / 动态字体无遮挡。
3. 截取 6.9" iPhone（1320×2868）和 13" iPad 截图（各 4–6 张：宣纸对决、五行暴击、朱砂字卷、今日文试、乌金夜色），上传至 App Store Connect 提交审核。

---

## 5. Apple App Store 编辑团队自荐模板（Today 推荐）

上线审核通过前 2–3 周，可通过 Apple 官方页面 [developer.apple.com/contact/app-store/promote](https://developer.apple.com/contact/app-store/promote/) 提交「App Store 编辑自荐」：

> **Pitch Summary (English — ready to submit):**
> *Radical Strike* (接字斩妖) turns the structural beauty of Chinese characters into a tactile, one-thumb action-puzzle game built with SwiftUI, SpriteKit, and Core Haptics.
>
> Instead of flashcards or multiple-choice quizzes, players slide an inkstone to catch falling Chinese radicals (`氵 + 可 = 河`) and forge them into elemental calligraphy weapons—countering a monster's Five-Element shield (Wood, Fire, Earth, Metal, Water) with authentic pentatonic guqin feedback and crisp tactile haptics.
>
> **Craft & Engineering Story:** Created by an independent scientist & developer, every single one of the 1,464 characters and 30 balanced radical decks is algorithmically verified against Unicode Unihan stroke conservation and Kangxi radical rules—zero ads, zero tracking, 100% offline, with a synchronized Daily Challenge and a vermilion seal Codex that makes Chinese character etymology feel like an art object on xuan paper.
