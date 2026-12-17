# PowerTower / 战力高塔 / 戦力の塔

<p align="center">
  <a href="https://llkasbc.itch.io/powertower"><strong>▶ Play in Browser on itch.io（浏览器在线试玩）</strong></a><br>
  <a href="#简体中文">简体中文</a> ·
  <a href="#english">English</a> ·
  <a href="#日本語">日本語</a>
</p>

---

## 简体中文

一款基于 **Godot 4** 开发的 2D 策略数值爬塔休闲解谜游戏（内置 **简体中文 / English / 日本語** 实时切换）。  
核心规则 10 秒上手，却需要步步精算——适合碎片时间随手来一局的无尽策略爬塔体验。

### 游戏特色
- **严格大于铁律（`>`）**：只有当你当前战力 **严格大于** 敌人时才能将其击杀并吞噬其战力；战力相等或更低将会直接阵亡。
- **三语原生支持**：支持 **简体中文 / English / 日本語**，首次启动按系统语言自动适配，可在「设置」中随时即时切换。
- **种子驱动的无尽关卡**：支持随机种子（`0`）或自定义种子，每关均通过求解器验证必有通路，难度随层数逐步攀升。
- **塔身逐层下沉**：除第 1 层外，每向上攻克新的一层，所在高塔整体随之下降一层，支持突破屏幕高度的超高层数挑战（支持鼠标滚轮、触屏滑动与右侧 `▲ / ▼` 按钮预览上方楼层）。
- **多机制策略博弈**：包含铁链封锁、战力药水（`+`）、金色圣剑（`×`）、诅咒陷阱（`-`）、虚空裂隙（`÷`）与每步成长的魔兽（`▲+N`），并内置「胜负视觉提示（`✓` / `!`）」与防误触「二次点击确认」。
- **自动断点续玩 & 游玩历史**：行动自动保存进度；「游玩历史」记录每局种子、攻克房间数与成绩，自动高亮各难度 `★最高纪录`，支持一键复制种子并指定起始关卡复盘。
- **四端支持**：支持 **Web 浏览器（HTML5）/ Windows / Linux / Android**。

### 难度说明

| 难度 | 初始难度系数 | 每关重试次数 | 地图视野 | 解锁条件 |
| --- | :---: | :---: | --- | --- |
| **简单模式** | `0.75×` | 无限次 | 完全透明 | 默认解锁 |
| **普通模式** | `1.00×` | 3 次 | 完全透明 | 默认解锁 |
| **困难模式** | `1.35×` | 3 次 | 迷雾视野（每塔仅显未击败的最下 2 层） | 默认解锁 |
| **炼狱模式** | `1.75×` | 1 次 | 迷雾视野（每塔仅显未击败的最下 2 层） | 困难模式首次通过第 5 关解锁 |

> **回退规则**：存活状态下使用「回退一步」不消耗重试次数；阵亡后的回退与重开本关均消耗 1 次重试次数（简单模式除外）。

### 操作方式
- **鼠标左键 / 触屏点击**：挑战未封锁的房间（移动端默认开启「二次点击确认」防误触，可在设置中开关）
- **鼠标滚轮 / 触屏上下滑动 / 右侧 `▲ ▼` 按钮**：预览高处楼层
- **`Z`**：回退一步 · **`R`**：重开本关 · **`ESC`**：保存并返回主菜单 / 关闭弹窗

### 下载与运行
前往右侧 **Releases** 下载对应平台安装包：
- **Web (HTML5)**：`PowerTower-v1.1.1-web.zip`
- **Windows (x86_64)**：`PowerTower-v1.1.1-windows-x86_64.exe`
- **Linux (x86_64)**：`PowerTower-v1.1.1-linux-x86_64`
- **Android (arm64)**：`PowerTower-v1.1.1-android-arm64.apk`

源码运行：安装 **Godot Engine 4.7+**，导入 `project.godot` 后按 `F5` 运行。

---

## English

A bite-sized **2D endless strategy number-climbing tower puzzle** built with **Godot 4**, featuring live **English / 简体中文 / 日本語** language switching.  
Easy to grasp in 10 seconds, endlessly replayable with deterministic seeded towers!

### Key Features
- **Strictly Greater Rule (`>`)**: Defeat enemies only when your Power is **strictly higher** than theirs (`Hero > Enemy`) to absorb their strength. Equal or lower power means instant defeat!
- **Trilingual Support**: Auto-detects system locale (**English / 简体中文 / 日本語**) and allows live switching anytime in Settings.
- **Seeded Endless Towers**: Play with random (`0`) or custom seeds. Every generated stage is solver-verified solvable, scaling smoothly as you climb.
- **Descending Tower Collapse**: Whenever you climb above 1F, that tower sinks by 1 floor, enabling tall multi-floor climbs beyond screen height (peek higher floors via mouse wheel, vertical touch drag, or the on-screen `▲ / ▼` buttons).
- **Rich Tactical Mechanics**: Iron chains, Power Potions (`+`), Sacred Swords (`×`), Curse Traps (`-`), Void Rifts (`÷`), and Growing Beasts (`▲+N` per turn), plus toggleable **Combat Hints (`✓` / `!`)** and **Tap-to-Preview** misclick protection.
- **Auto-Save & Play History**: Every move auto-saves. Play History tracks seeds, stages cleared, total rooms conquered, and highlights your `★BEST` run per difficulty — with one-click seed copy and custom-stage replay.
- **Cross-Platform**: **Web (HTML5) / Windows / Linux / Android**.

### Difficulties

| Difficulty | Scaling | Retries / Stage | Visibility | Unlock Requirement |
| --- | :---: | :---: | --- | --- |
| **Easy** | `0.75×` | Unlimited | Full Visibility | Unlocked |
| **Normal** | `1.00×` | 3 | Full Visibility | Unlocked |
| **Hard** | `1.35×` | 3 | Fog of War (lowest 2 uncleared floors) | Unlocked |
| **Hell** | `1.75×` | 1 | Fog of War (lowest 2 uncleared floors) | Clear Stage 5+ in Hard Mode |

> **Undo Rule**: Undoing while alive is always free. Undoing or restarting after defeat consumes 1 retry (except in Easy Mode).

### Controls
- **Left Click / Tap**: Challenge an unlocked room (Tap-to-Preview enabled by default on mobile; toggleable in Settings)
- **Mouse Wheel / Vertical Swipe / Right `▲ ▼` Buttons**: Peek upper floors
- **`Z`**: Undo · **`R`**: Restart Stage · **`ESC`**: Save & Menu / Close Overlay

### Download & Run
Download pre-built binaries from **Releases**:
- **Web (HTML5)**: `PowerTower-v1.1.1-web.zip`
- **Windows (x86_64)**: `PowerTower-v1.1.1-windows-x86_64.exe`
- **Linux (x86_64)**: `PowerTower-v1.1.1-linux-x86_64`
- **Android (arm64)**: `PowerTower-v1.1.1-android-arm64.apk`

From source: Install **Godot Engine 4.7+**, open `project.godot`, and press `F5`.

---

## 日本語

**Godot 4** で制作された、手軽で奥深い **2D 数値計算タワー攻略パズル** です（**日本語 / English / 简体中文** のリアルタイム切替に対応）。  
ルールは10秒で理解できるほどシンプルながら、一手ごとの戦略が勝敗を分けます。

### 主な特徴
- **「厳密に大きい（`>`）」鉄則**：自分の戦力が敵より **厳密に高い** 場合のみ撃破して戦力を吸収できます。同値または以下だと即敗北となります。
- **3言語ネイティブ対応**：起動時にシステム言語を自動判別し、「設定」からいつでも **日本語 / English / 简体中文** を切り替えられます。
- **シード値による無限ステージ**：ランダム（`0`）または任意のシード値で、クリア保証済みの塔を自動生成。進むほど難易度が上昇します。
- **塔の沈降システム**：2階以上へ登るたび、その塔全体が1階ぶん沈み込み、画面の高さを超える高層タワー攻略を実現（マウスホイール・縦スワイプ・右側の `▲ / ▼` ボタンで上階を確認可能）。
- **多彩なギミック**：鎖の封印、戦力ポーション（`+`）、黄金の聖剣（`×`）、呪いの罠（`-`）、虚空の裂け目（`÷`）、毎手成長する魔獣（`▲+N`）。「勝敗ヒント（`✓` / `!`）」や誤操作防止の「2回タップ確認」も設定可能。
- **自動中断セーブ＆プレイ履歴**：行動ごとに自動保存。プレイ履歴ではシード値・制覇部屋数・成績を記録し、各難易度の `★最高記録` を強調表示。ワンクリックでシードコピー＆指定ステージからの復習が可能です。
- **4プラットフォーム対応**：**Web（HTML5）/ Windows / Linux / Android**。

### 難易度一覧

| 難易度 | 初期係数 | リトライ回数 / 層 | 視界 | 解放条件 |
| --- | :---: | :---: | --- | --- |
| **イージー (Easy)** | `0.75×` | 無制限 | 全フロア可視 | 初期解放 |
| **ノーマル (Normal)** | `1.00×` | 3 回 | 全フロア可視 | 初期解放 |
| **ハード (Hard)** | `1.35×` | 3 回 | 霧視界（未撃破の下2階のみ） | 初期解放 |
| **ヘル (Hell)** | `1.75×` | 1 回 | 霧視界（未撃破の下2階のみ） | ハードで第5層以上を初回クリア |

> **1手戻すルール**：生存中の「1手戻す」はリトライ回数を消費しません。敗北後の「1手戻す」および「やり直し」はリトライ回数を1消費します（イージーを除く）。

### 操作方法
- **左クリック / タップ**：解放済みの部屋に挑戦（モバイルでは「2回タップ確認」が初期オン、設定で変更可）
- **マウスホイール / 縦スワイプ / 右側 `▲ ▼` ボタン**：上階のプレビュー
- **`Z`**：1手戻す · **`R`**：ステージやり直し · **`ESC`**：保存してメニューへ / ウィンドウを閉じる

### ダウンロード・実行方法
右側の **Releases** から各プラットフォーム版を入手できます：
- **Web (HTML5)**：`PowerTower-v1.1.1-web.zip`
- **Windows (x86_64)**：`PowerTower-v1.1.1-windows-x86_64.exe`
- **Linux (x86_64)**：`PowerTower-v1.1.1-linux-x86_64`
- **Android (arm64)**：`PowerTower-v1.1.1-android-arm64.apk`

ソースから実行：**Godot Engine 4.7+** をインストールし、`project.godot` を開いて `F5` で起動します。

---

## License & Credits / 开源协议与素材鸣谢 / ライセンス

- **Source Code**: [MIT License](./LICENSE)
- **Audio (BGM / SFX)**: OpenGameArt, **CC0 1.0 Public Domain** — see [`assets/CREDITS_CC0.txt`](./assets/CREDITS_CC0.txt)
- **Font**: Source Han Sans (`SourceHanSansCN-Regular.otf`, subsetted for zh/en/ja web performance), **SIL Open Font License 1.1** — see [`assets/fonts/LICENSE_OFL.txt`](./assets/fonts/LICENSE_OFL.txt)
- **Engine**: Built with [Godot Engine](https://godotengine.org/) (MIT License)
