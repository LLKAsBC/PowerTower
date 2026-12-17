class_name I18n
extends RefCounted

const LANG_ZH := "zh"
const LANG_EN := "en"
const LANG_JA := "ja"
const LANG_ORDER := [LANG_ZH, LANG_EN, LANG_JA]

static var current_lang: String = LANG_ZH

const LANG_LABELS := {
	LANG_ZH: "简体中文",
	LANG_EN: "English",
	LANG_JA: "日本語",
}

const STRINGS := {
	# Title & Main Menu
	"game_title": {
		"zh": "战 力 高 塔",
		"en": "POWER TOWER",
		"ja": "戦 力 の 塔",
	},
	"game_subtitle": {
		"zh": "◆  无 尽 策 略 数 值 爬 塔  ◆",
		"en": "◆  ENDLESS NUMBER STRATEGY  ◆",
		"ja": "◆  無 尽 の 戦 略 数 値 タ ワ ー  ◆",
	},
	"btn_start": {"zh": "开始游戏", "en": "Start Game", "ja": "ゲーム開始"},
	"btn_continue": {"zh": "继续游戏", "en": "Continue", "ja": "つづきから"},
	"btn_history": {"zh": "游玩历史", "en": "Play History", "ja": "プレイ履歴"},
	"btn_settings": {"zh": "设置", "en": "Settings", "ja": "設定"},
	"btn_quit": {"zh": "退出游戏", "en": "Quit", "ja": "終了"},
	"no_save_hint": {
		"zh": "暂无断点存档，请点击「开始游戏」开启新冒险",
		"en": "No active save. Click 'Start Game' to begin a new run.",
		"ja": "中断セーブなし。「ゲーム開始」で新たな挑戦を始めましょう",
	},
	"save_summary": {
		"zh": "自动断点存档：%s · 第 %d 关 · %s · 种子 %s",
		"en": "Auto-Save: %s · Lv.%d · %s · Seed %s",
		"ja": "自動セーブ：%s・第%d層・%s・シード %s",
	},
	"retry_inf_short": {"zh": "无限重试", "en": "∞ Retries", "ja": "リトライ∞"},
	"retry_left_short": {"zh": "剩 %d 次重试", "en": "%d Retries Left", "ja": "残り%d回"},
	"records_summary": {
		"zh": "最高通关纪录  |  简单:%d关  普通:%d关  困难:%d关  炼狱:%s",
		"en": "Best Stage  |  Easy:%d  Normal:%d  Hard:%d  Hell:%s",
		"ja": "最高記録  |  簡単:%d  普通:%d  困難:%d  煉獄:%s",
	},
	"stage_num_short": {"zh": "%d关", "en": "Lv.%d", "ja": "%d層"},
	"locked_short": {"zh": "未解锁", "en": "Locked", "ja": "未解放"},

	# Difficulties
	"diff_easy_name": {"zh": "简单模式", "en": "Easy Mode", "ja": "イージー"},
	"diff_easy_short": {"zh": "简单", "en": "Easy", "ja": "簡単"},
	"diff_easy_desc": {
		"zh": "难度系数 0.75× · 无限重试 · 地图完全透明",
		"en": "0.75× Scaling · Unlimited Retries · Full Visibility",
		"ja": "難易度 0.75×・リトライ無制限・全フロア可視",
	},
	"diff_normal_name": {"zh": "普通模式", "en": "Normal Mode", "ja": "ノーマル"},
	"diff_normal_short": {"zh": "普通", "en": "Normal", "ja": "普通"},
	"diff_normal_desc": {
		"zh": "难度系数 1.00× · 每关 3 次重试 · 地图完全透明",
		"en": "1.00× Scaling · 3 Retries / Stage · Full Visibility",
		"ja": "難易度 1.00×・各ステージ3回リトライ・全フロア可視",
	},
	"diff_hard_name": {"zh": "困难模式", "en": "Hard Mode", "ja": "ハード"},
	"diff_hard_short": {"zh": "困难", "en": "Hard", "ja": "困難"},
	"diff_hard_desc": {
		"zh": "难度系数 1.35× · 每关 3 次重试 · 迷雾视野（未击败最下2层）",
		"en": "1.35× Scaling · 3 Retries / Stage · Fog (Lowest 2 Uncleared)",
		"ja": "難易度 1.35×・3回リトライ・霧視界（未撃破の下2階のみ）",
	},
	"diff_hell_name": {"zh": "炼狱模式", "en": "Hell Mode", "ja": "ヘル"},
	"diff_hell_short": {"zh": "炼狱", "en": "Hell", "ja": "煉獄"},
	"diff_hell_desc": {
		"zh": "难度系数 1.75× · 每关仅 1 次重试 · 迷雾视野（未击败最下2层）",
		"en": "1.75× Scaling · 1 Retry / Stage · Fog (Lowest 2 Uncleared)",
		"ja": "難易度 1.75×・リトライ1回のみ・霧視界（未撃破の下2階のみ）",
	},
	"hell_unlock_req": {
		"zh": "困难模式首次通过第 5 关及以上解锁",
		"en": "Unlock by clearing Stage 5+ in Hard Mode",
		"ja": "ハードで第5ステージ以上クリアで解放",
	},

	# Difficulty & Seed Screen
	"diff_screen_title": {"zh": "选择难度与地图种子", "en": "Select Difficulty & World Seed", "ja": "難易度とシード選択"},
	"btn_back_menu": {"zh": "返回主菜单", "en": "Main Menu", "ja": "メインへ"},
	"seed_label": {"zh": "地图种子：", "en": "World Seed:", "ja": "シード値："},
	"seed_placeholder": {
		"zh": "0 = 随机种子；输入非 0 种子可指定起始关卡复盘",
		"en": "0 = Random seed; enter custom seed to pick start stage",
		"ja": "0 = ランダム；指定シードで開始ステージを選択可能",
	},
	"btn_paste": {"zh": "粘贴种子", "en": "Paste", "ja": "貼付"},
	"btn_random_zero": {"zh": "设为随机(0)", "en": "Random (0)", "ja": "ランダム(0)"},
	"start_level_label": {"zh": "起始关卡：", "en": "Start Stage:", "ja": "開始ステージ："},
	"start_level_prefix": {"zh": "第 ", "en": "Lv. ", "ja": "第 "},
	"start_level_suffix": {"zh": " 关", "en": "", "ja": " 層"},
	"seed_random_hint": {
		"zh": "种子为 0（随机）：开局将自动生成新种子并从第 1 关开始。",
		"en": "Seed 0 (Random): Generates a fresh seed starting at Stage 1.",
		"ja": "シード0（ランダム）：新規シードで第1ステージから開始。",
	},
	"seed_custom_hint": {
		"zh": "已启用自定义种子复盘：可自由选择从第几关开始挑战！",
		"en": "Custom Seed Replay: Pick any starting stage to practice!",
		"ja": "カスタムシード復習モード：任意のステージから開始可能！",
	},
	"paste_web_hint": {
		"zh": "浏览器限制自动粘贴，请点击种子框后按 Ctrl+V 粘贴。",
		"en": "Browser blocked auto-paste. Click the seed box and press Ctrl+V.",
		"ja": "ブラウザ制限により自動貼付不可。入力欄をクリックし Ctrl+V で貼付してください。",
	},
	"diff_locked_card": {"zh": "  [未解锁] %s\n  %s\n  %s", "en": "  [LOCKED] %s\n  %s\n  %s", "ja": "  [未解放] %s\n  %s\n  %s"},
	"best_level_fmt": {"zh": "最高通关：第 %d 关", "en": "Best: Stage %d", "ja": "最高：第%d層"},
	"not_cleared_yet": {"zh": "尚未通关", "en": "Not cleared", "ja": "未クリア"},
	"diff_warning_has_save": {
		"zh": "提示：开启新冒险将覆盖当前断点存档，但旧记录仍保留在「游玩历史」中。",
		"en": "Note: Starting a new run replaces the active auto-save (kept in Play History).",
		"ja": "注意：新規開始すると中断セーブは上書きされます（履歴には残ります）。",
	},
	"diff_warning_no_save": {
		"zh": "不同难度拥有不同初始难度系数，爬塔时每上一层塔身将自动下降一层。",
		"en": "Each difficulty scales uniquely. Climbing above 1F collapses the tower by 1 floor.",
		"ja": "難易度ごとに係数が異なり、2階以上へ登るたび塔が1階ずつ沈みます。",
	},
	"launch_random": {"zh": "踏入无尽高塔（随机种子 · 第 1 关）", "en": "Enter the Tower (Random Seed · Stage 1)", "ja": "無尽の塔へ挑む（ランダム・第1層）"},
	"launch_custom": {"zh": "踏入无尽高塔（种子 %s · 从第 %d 关开始）", "en": "Enter the Tower (Seed %s · Stage %d)", "ja": "無尽の塔へ挑む（シード %s・第%d層〜）"},

	# History Screen
	"history_title": {"zh": "游 玩 历 史", "en": "PLAY HISTORY", "ja": "プ レ イ 履 歴"},
	"history_summary": {"zh": "共 %d 条游玩记录（最多保存 %d 条）", "en": "%d runs recorded (max %d)", "ja": "全 %d 件（最大 %d 件保存）"},
	"history_empty": {
		"zh": "\n\n暂无游玩历史记录，点击「开始游戏」完成你的第一次爬塔吧！",
		"en": "\n\nNo play history yet. Start a run to record your climb!",
		"ja": "\n\nプレイ履歴がまだありません。「ゲーム開始」で塔へ挑みましょう！",
	},
	"seed_prefix": {"zh": "种子：%s", "en": "Seed: %s", "ja": "シード：%s"},
	"replay_tag": {"zh": "  [复盘·自第%d关]", "en": "  [Replay Lv.%d]", "ja": "  [復習・第%d層〜]"},
	"best_badge": {"zh": "  ★最高纪录", "en": "  ★BEST", "ja": "  ★最高記録"},
	"peak_power_fmt": {"zh": " · 最高战力 %d", "en": " · Peak Power %d", "ja": "・最大戦力 %d"},
	"floors_climbed_fmt": {"zh": " · 攻克 %d 房间", "en": " · %d Rooms", "ja": "・%d部屋制覇"},
	"cleared_total_fmt": {"zh": "（通过 %d 关）", "en": " (%d cleared)", "ja": "（%d層クリア）"},
	"btn_copy_seed": {"zh": "复制种子", "en": "Copy Seed", "ja": "シードコピー"},
	"btn_copied": {"zh": "✓ 已复制", "en": "✓ Copied", "ja": "✓ コピー済"},
	"btn_replay_level": {"zh": "复盘第%d关", "en": "Replay Lv.%d", "ja": "第%d層を復習"},
	"hist_active_level": {"zh": "进行中 · 当前第 %d 关", "en": "In Progress · Stage %d", "ja": "進行中・第%d層"},
	"hist_active_cleared": {"zh": "进行中 · 已通过第 %d 关", "en": "In Progress · Cleared Stage %d", "ja": "進行中・第%d層クリア"},
	"hist_ended_dead": {"zh": "挑战终结 · 阵亡于第 %d 关", "en": "Run Over · Defeated at Stage %d", "ja": "挑戦終了・第%d層で敗北"},
	"hist_ended_manual": {"zh": "主动结束 · 止步第 %d 关", "en": "Ended · Stopped at Stage %d", "ja": "手動終了・第%d層で終了"},
	"hist_abandoned": {"zh": "已中断 · 止步第 %d 关", "en": "Interrupted · Stage %d", "ja": "中断・第%d層"},

	# Settings Overlay
	"settings_title": {"zh": "游 戏 设 置", "en": "SETTINGS", "ja": "設 定"},
	"set_lang": {"zh": "界面语言", "en": "Language", "ja": "表示言語"},
	"set_bgm": {"zh": "背景音乐", "en": "Music (BGM)", "ja": "BGM音量"},
	"set_sfx": {"zh": "游戏音效", "en": "Sound (SFX)", "ja": "効果音"},
	"set_combat_hints": {"zh": "胜负视觉提示", "en": "Combat Hints", "ja": "勝敗ヒント表示"},
	"set_touch_confirm": {"zh": "二次点击确认（防误触）", "en": "Tap-to-Preview (Confirm)", "ja": "2回タップ確認（誤操作防止）"},
	"set_display": {"zh": "显示模式", "en": "Display Mode", "ja": "画面モード"},
	"opt_on": {"zh": "开启", "en": "ON", "ja": "オン"},
	"opt_off": {"zh": "关闭", "en": "OFF", "ja": "オフ"},
	"opt_fullscreen": {"zh": "全屏模式", "en": "Fullscreen", "ja": "フルスクリーン"},
	"opt_windowed": {"zh": "窗口模式", "en": "Windowed", "ja": "ウィンドウ"},
	"btn_end_run": {"zh": "结束本局游戏", "en": "End Current Run", "ja": "この挑戦を終了"},
	"btn_end_run_confirm": {"zh": "再次点击确认结束本局并记录历史", "en": "Click Again to Confirm End Run", "ja": "もう一度クリックして終了確定"},
	"btn_reset_data": {"zh": "重置断点存档、历史记录与通关纪录", "en": "Reset All Saves & Records", "ja": "全セーブ・記録をリセット"},
	"btn_reset_confirm": {"zh": "再次点击确认清空全部进度（含历史与炼狱解锁）", "en": "Click Again to Wipe All Progress & Unlocks", "ja": "もう一度クリックで全進捗を消去"},
	"btn_reset_done": {"zh": "已清空全部进度！", "en": "All Progress Cleared!", "ja": "全データをリセットしました！"},
	"btn_close_settings": {"zh": "完成并返回", "en": "Done", "ja": "閉じる"},

	# Rules / First-Time Tutorial Overlay
	"rules_title": {"zh": "核心玩法规则", "en": "HOW TO PLAY", "ja": "遊び方・基本ルール"},
	"rules_1_title": {"zh": "◆ 1. 严格大于铁律（>）", "en": "◆ 1. Strictly Greater Rule (>)", "ja": "◆ 1. 厳密に大きい戦力（>）"},
	"rules_1_body": {
		"zh": "只有「我方战力 > 敌方战力」才能击杀敌人并吞噬其战力；战力相等或低于敌人会立刻阵亡！",
		"en": "You can only defeat enemies whose Power is STRICTLY LOWER than yours (Hero > Enemy). Equal power means defeat!",
		"ja": "自分の戦力が敵より「厳密に高い（>）」場合のみ撃破して戦力を吸収できます。同値・以下は即敗北！",
	},
	"rules_2_title": {"zh": "◆ 2. 铁链封锁与塔身下降", "en": "◆ 2. Iron Chains & Descending Towers", "ja": "◆ 2. 鎖の封印と塔の沈降"},
	"rules_2_body": {
		"zh": "带铁链的房间必须先清空正下方房间才能解锁。每攻克 2F 及以上新层，所在高塔会自动下降一层，斩杀塔顶 BOSS 即过关！",
		"en": "Chained rooms unlock once the floor below is cleared. Climbing above 1F sinks the tower by 1 floor. Slay the BOSS to clear the stage!",
		"ja": "鎖の部屋は真下の階をクリアすると解放されます。2階以上へ登ると塔が1階沈みます。頂上のBOSS撃破でクリア！",
	},
	"rules_3_title": {"zh": "◆ 3. 特殊房间与迷雾", "en": "◆ 3. Buffs, Traps & Fog of War", "ja": "◆ 3. 特殊部屋と霧視界"},
	"rules_3_body": {
		"zh": "药水(+)、圣剑(×)提升战力；陷阱(- / ÷)削弱战力且归零即死；成长魔兽(▲+N)每步变强；困难/炼狱仅显示未击败的最下 2 层。",
		"en": "Potions (+) & Swords (×) boost power. Traps (- / ÷) reduce power (0 = death). Beasts (▲+N) grow every move. Hard/Hell hide upper floors in fog.",
		"ja": "ポーション(+)・聖剣(×)で強化、罠(- / ÷)で減少（0以下で敗北）、成長魔獣(▲+N)は毎手強化。困難・煉獄は霧視界あり。",
	},
	"btn_got_it": {"zh": "明白了，开始战斗！", "en": "Got It!", "ja": "わかった！"},

	# HUD
	"hud_menu": {"zh": "主菜单", "en": "Menu", "ja": "メニュー"},
	"hud_level_fmt": {"zh": "第 %d 关 [%s]", "en": "Stage %d [%s]", "ja": "第 %d 層 [%s]"},
	"hud_seed_fmt": {"zh": "种子：%s%s", "en": "Seed: %s%s", "ja": "シード：%s%s"},
	"hud_replay_note": {"zh": " · 自第%d关复盘", "en": " · Replay Lv.%d", "ja": "・第%d層〜復習"},
	"hud_retry_inf": {"zh": "重试: ∞", "en": "Retries: ∞", "ja": "リトライ: ∞"},
	"hud_retry_fmt": {"zh": "重试: %d/%d", "en": "Retries: %d/%d", "ja": "リトライ: %d/%d"},
	"hud_steps_fmt": {"zh": "步数 %d", "en": "Steps %d", "ja": "手数 %d"},
	"hud_undo": {"zh": "回退一步(Z)", "en": "Undo(Z)", "ja": "1手戻す(Z)"},
	"hud_undo_cost": {"zh": "回退一步(-1)", "en": "Undo(-1)", "ja": "戻す(-1)"},
	"hud_retry": {"zh": "重开(R)", "en": "Restart(R)", "ja": "やり直し(R)"},
	"hud_retry_cost": {"zh": "重开(-1)", "en": "Retry(-1)", "ja": "再挑戦(-1)"},
	"hud_hint": {"zh": "提示", "en": "Hint", "ja": "ヒント"},
	"hud_rules": {"zh": "规则", "en": "?", "ja": "ルール"},
	"hud_settings": {"zh": "设置", "en": "Settings", "ja": "設定"},

	# Arena & Tooltips
	"pedestal_label": {"zh": "勇者起点", "en": "Hero Start", "ja": "勇者スタート"},
	"tower_single": {"zh": "魔物之塔", "en": "Tower 1", "ja": "魔の塔"},
	"tower_n": {"zh": "魔塔 %d", "en": "Tower %d", "ja": "魔塔 %d"},
	"tower_status_base": {"zh": "%s (%d/%d层)", "en": "%s (%d/%dF)", "ja": "%s (%d/%dF)"},
	"tower_status_climbed": {"zh": "%s · 已登%d/%d层", "en": "%s · %d/%dF", "ja": "%s・%d/%dF"},
	"tower_above_fog": {"zh": "▲ 上方还有 %d 层", "en": "▲ +%d Floors", "ja": "▲ 上に+%d階"},
	"tower_above_scroll": {"zh": "▲ +%d 层 (滚轮/滑动)", "en": "▲ +%dF (Scroll)", "ja": "▲ +%d階 (スクロール)"},
	"room_cleared": {"zh": "已清空", "en": "Cleared", "ja": "クリア済"},
	"room_unknown": {"zh": "未知区域", "en": "Unknown", "ja": "未知エリア"},
	"tip_default": {
		"zh": "点击任意未封锁的房间发起挑战！（快捷键：Z 回退 · R 重开 · ESC 主菜单）",
		"en": "Click any unlocked room to attack! (Keys: Z Undo · R Restart · ESC Menu)",
		"ja": "解放済みの部屋をクリックして挑戦！（Z:戻す・R:やり直し・ESC:メニュー）",
	},
	"tip_default_tall": {
		"zh": "点击未封锁房间发起挑战！每上新层塔身下降 1 层（滚轮/右侧按钮可预览上方楼层）",
		"en": "Click unlocked rooms to climb! Towers descend 1 floor per climb (Scroll or ▲▼ to peek).",
		"ja": "部屋をクリックして攻略！登るたび塔が1階沈みます（スクロール/▲▼で上階確認）",
	},
	"tip_default_fog": {
		"zh": "迷雾模式：每塔仅显未击败的最下 %d 层 · 每上新层塔身自动下降 1 层！",
		"en": "Fog Mode: Only the lowest %d uncleared floors per tower are visible!",
		"ja": "霧モード：各塔は未撃破の下%d階のみ表示。登るたび塔が1階沈みます！",
	},
	"tip_tap_confirm_suffix": {
		"zh": "  【再次点击此房间确认出击！】",
		"en": "  [Tap again to confirm!]",
		"ja": "  【もう一度タップで出撃！】",
	},
	"tip_fog_room": {
		"zh": "[%dF] 【迷雾笼罩】请先击败该塔下方的房间以展开视野。",
		"en": "[%dF] [Fog] Clear lower floors in this tower to reveal this room.",
		"ja": "[%dF] 【霧に覆われている】下の階を撃破すると視界が開けます。",
	},
	"tip_cleared_room": {
		"zh": "[%dF] 该房间已被清空。",
		"en": "[%dF] This room is already cleared.",
		"ja": "[%dF] この部屋はクリア済みです。",
	},
	"tip_locked_prefix": {
		"zh": "【已封锁：需先清空正下方房间】 ",
		"en": "[LOCKED: Clear floor below first] ",
		"ja": "【封印中：真下の階を先に攻略】 ",
	},
	"tip_enemy_kill": {"zh": "可击杀，战力 +%d → %d", "en": "Can defeat! Power +%d → %d", "ja": "撃破可能！戦力 +%d → %d"},
	"tip_enemy_die": {"zh": "战力不足（需 > %d），攻击将阵亡！", "en": "Too strong (need > %d) — Lethal!", "ja": "戦力不足（>%d 必要）— 敗北！"},
	"tip_enemy_fmt": {"zh": "魔物（战力 %d）：%s", "en": "Enemy (Power %d): %s", "ja": "魔物（戦力 %d）：%s"},
	"tip_grow_fmt": {"zh": "成长魔兽（当前 %d，每行动 +%d）：%s", "en": "Growing Beast (%d, +%d/turn): %s", "ja": "成長魔獣（現在 %d、毎手+%d）：%s"},
	"tip_boss_kill": {"zh": "可斩杀魔王，直接通关！", "en": "Can slay the BOSS to clear stage!", "ja": "魔王を討伐してステージクリア可能！"},
	"tip_boss_die": {"zh": "魔王过强（需战力 > %d），现在挑战必死！", "en": "BOSS too strong (need > %d) — Lethal!", "ja": "魔王が強すぎる（>%d 必要）— 敗北！"},
	"tip_boss_fmt": {"zh": "终极魔王（战力 %d）：%s", "en": "BOSS (Power %d): %s", "ja": "魔王（戦力 %d）：%s"},
	"tip_buff_add": {"zh": "战力药水（+%d）：安全拾取，战力提升至 %d。", "en": "Power Potion (+%d): Safe pickup → Power %d.", "ja": "戦力ポーション（+%d）：戦力が %d に上昇。"},
	"tip_buff_mul": {"zh": "金色圣剑（×%d）：安全拾取，当前战力翻倍至 %d！", "en": "Sacred Sword (×%d): Safe pickup → Power %d!", "ja": "黄金の聖剣（×%d）：戦力が %d に倍増！"},
	"tip_trap_sub_ok": {"zh": "扣除 %d 战力 → 剩余 %d。", "en": "Lose %d Power → %d left.", "ja": "戦力 -%d → 残り %d。"},
	"tip_trap_sub_die": {"zh": "扣除 %d 后战力归零，踏入即死！", "en": "Losing %d drops Power to 0 — Lethal!", "ja": "-%d で戦力0以下になり敗北！"},
	"tip_trap_sub_fmt": {"zh": "诅咒陷阱（-%d）：%s", "en": "Curse Trap (-%d): %s", "ja": "呪いの罠（-%d）：%s"},
	"tip_trap_div_ok": {"zh": "战力除以 %d → 剩余 %d。", "en": "Divide Power by %d → %d left.", "ja": "戦力 ÷%d → 残り %d。"},
	"tip_trap_div_die": {"zh": "腰斩后战力归零，踏入即死！", "en": "Dividing drops Power to 0 — Lethal!", "ja": "÷%d で戦力0になり敗北！"},
	"tip_trap_div_fmt": {"zh": "虚空裂隙（÷%d）：%s", "en": "Void Rift (÷%d): %s", "ja": "虚空の裂け目（÷%d）：%s"},
	"hint_next_tower": {"zh": "建议下一步挑战「魔塔%d」", "en": "Hint: Try challenging 「Tower %d」 next", "ja": "ヒント：次は「魔塔%d」への挑戦がおすすめ"},
	"hint_fallback": {
		"zh": "合理安排击杀与增益顺序，战力严格大于敌人即可击杀！",
		"en": "Plan your order carefully — your Power must be strictly greater than enemies!",
		"ja": "敵より厳密に高い戦力を保ちつつ、強化の順番を工夫しましょう！",
	},

	# Floaters & Death reasons
	"flt_fog": {"zh": "迷雾笼罩!", "en": "Shrouded in Fog!", "ja": "霧の中!"},
	"flt_locked": {"zh": "需先清空楼下!", "en": "Clear Below First!", "ja": "下の階を先に!"},
	"flt_weak": {"zh": "战力不足!", "en": "Too Weak!", "ja": "戦力不足!"},
	"flt_mul_burst": {"zh": "×%d 爆发!", "en": "×%d SURGE!", "ja": "×%d 覚醒!"},
	"flt_zero": {"zh": "战力归零!", "en": "Power Zero!", "ja": "戦力ゼロ!"},
	"flt_unlock": {"zh": "破封!", "en": "Unsealed!", "ja": "封印解除!"},
	"flt_reveal": {"zh": "迷雾散去!", "en": "Fog Cleared!", "ja": "視界解放!"},
	"die_equal": {
		"zh": "你的战力（%d）与敌人（%d）相同——规则要求「严格大于」才能获胜，你阵亡了！",
		"en": "Your Power (%d) equals the enemy (%d) — you must be STRICTLY GREATER to win!",
		"ja": "戦力(%d)が敵(%d)と同値です。勝利には「厳密に上回る」必要があります！",
	},
	"die_higher": {
		"zh": "敌人战力（%d）高于你的战力（%d），挑战失败！",
		"en": "Enemy Power (%d) is higher than yours (%d). Defeated!",
		"ja": "敵の戦力(%d)があなた(%d)を上回っています。敗北！",
	},
	"die_trap_sub": {
		"zh": "踏入诅咒陷阱（-%d）后战力归零，你倒在了塔中！",
		"en": "The Curse Trap (-%d) reduced your Power to 0!",
		"ja": "呪いの罠(-%d)により戦力が0になりました！",
	},
	"die_trap_div": {
		"zh": "穿过虚空裂隙（÷%d）后战力归零，你被虚空吞噬了！",
		"en": "The Void Rift (÷%d) reduced your Power to 0!",
		"ja": "虚空の裂け目(÷%d)により戦力が0になりました！",
	},
	"die_resume_fallback": {
		"zh": "上次行动阵亡，请选择重开本关或回退一步。",
		"en": "Defeated on last move. Choose Restart or Undo.",
		"ja": "前回の行動で敗北しました。再挑戦または1手戻すを選択してください。",
	},

	# Modals
	"vic_title": {"zh": "第 %d 关 · 讨伐成功！", "en": "Stage %d · Cleared!", "ja": "第 %d 層・討伐成功！"},
	"vic_body": {
		"zh": "魔王灰飞烟灭！下一座更高、更险峻的魔塔正在前方等待。",
		"en": "The BOSS has fallen! A taller, deadlier tower awaits ahead.",
		"ja": "魔王を撃破！さらに高く険しい魔塔が待ち受けています。",
	},
	"vic_unlock_hell": {
		"zh": "★ 成就达成！困难模式首次突破第 5 关，已永久解锁【炼狱模式】！",
		"en": "★ UNLOCKED! Cleared Stage 5 in Hard Mode — [Hell Mode] is now available!",
		"ja": "★ 実績解除！ハードで第5層を突破し【ヘルモード】が解放されました！",
	},
	"vic_new_best": {"zh": "  ★新纪录!", "en": "  ★NEW BEST!", "ja": "  ★新記録!"},
	"vic_perfect": {"zh": "  [超越/达到参考解!]", "en": "  [Optimal+!]", "ja": "  [最適解以上!]"},
	"vic_ref_power": {"zh": "  (参考路线 %d)", "en": "  (Ref %d)", "ja": "  (参考 %d)"},
	"vic_stats": {
		"zh": "难度：%s%s  |  种子：%s\n最终战力：%d%s\n本关步数：%d 步  |  累计攻克：%d 房间",
		"en": "Mode: %s%s  |  Seed: %s\nFinal Power: %d%s\nSteps: %d  |  Total Rooms Cleared: %d",
		"ja": "難易度：%s%s  |  シード：%s\n最終戦力：%d%s\n手数：%d手  |  累計制覇：%d部屋",
	},
	"btn_next_level": {"zh": "进入第 %d 关", "en": "Next: Stage %d", "ja": "第 %d 層へ進む"},
	"btn_save_menu": {"zh": "保存并返回主菜单", "en": "Save & Menu", "ja": "保存してメニューへ"},

	"over_title": {"zh": "挑 战 终 结", "en": "RUN OVER", "ja": "挑 戦 終 了"},
	"over_body_suffix": {
		"zh": "\n本关重试次数已耗尽，本局种子与成绩已写入「游玩历史」。",
		"en": "\nNo retries remaining. Your seed & result were saved to Play History.",
		"ja": "\nリトライ回数が尽きました。シードと成績はプレイ履歴に保存されました。",
	},
	"over_stats": {
		"zh": "难度：%s  |  种子：%s\n通过关卡：%d 关（止步第 %d 关）  |  累计攻克：%d 房间\n历史最高：%d 关",
		"en": "Mode: %s  |  Seed: %s\nCleared: %d (Stopped at Stage %d)  |  Rooms: %d\nAll-Time Best: Stage %d",
		"ja": "難易度：%s  |  シード：%s\nクリア数：%d（第%d層で終了）  |  制覇：%d部屋\n自己ベスト：第%d層",
	},
	"btn_review_level": {"zh": "复盘第 %d 关", "en": "Replay Stage %d", "ja": "第%d層を復習"},
	"btn_new_game": {"zh": "新游戏", "en": "New Run", "ja": "新規挑戦"},
	"btn_main_menu": {"zh": "主菜单", "en": "Menu", "ja": "メニュー"},

	"def_title": {"zh": "挑战失败", "en": "DEFEATED", "ja": "挑 戦 失 敗"},
	"def_easy_stats": {
		"zh": "简单模式：无限次重试与回退，换个顺序再试一次！",
		"en": "Easy Mode: Unlimited retries & undo — try a different order!",
		"ja": "イージー：リトライ＆やり直し無制限。別の順番を試しましょう！",
	},
	"def_limited_stats": {
		"zh": "%s · 本关剩余重试次数：%d / %d 次",
		"en": "%s · Retries Remaining: %d / %d",
		"ja": "%s・残りリトライ回数：%d / %d 回",
	},
	"btn_modal_undo": {"zh": "回退一步(Z)", "en": "Undo (Z)", "ja": "1手戻す(Z)"},
	"btn_modal_undo_cost": {"zh": "回退一步 (-1重试)", "en": "Undo (-1 Retry)", "ja": "1手戻す (-1回)"},
	"btn_modal_retry": {"zh": "重开本关(R)", "en": "Restart (R)", "ja": "やり直し(R)"},
	"btn_modal_retry_cost": {"zh": "重开本关 (-1重试)", "en": "Restart (-1 Retry)", "ja": "再挑戦 (-1回)"},
}


static func detect_default_lang() -> String:
	var loc := OS.get_locale().to_lower()
	if loc.begins_with("zh"):
		return LANG_ZH
	if loc.begins_with("ja"):
		return LANG_JA
	return LANG_EN


static func set_lang(lang: String) -> void:
	if lang in LANG_ORDER:
		current_lang = lang
	else:
		current_lang = detect_default_lang()


static func cycle_lang() -> String:
	var idx := LANG_ORDER.find(current_lang)
	if idx < 0:
		idx = 0
	current_lang = LANG_ORDER[(idx + 1) % LANG_ORDER.size()]
	return current_lang


static func get_lang_label(lang: String = "") -> String:
	var k := current_lang if lang.is_empty() else lang
	return String(LANG_LABELS.get(k, "English"))


static func tr_key(key: String) -> String:
	if not STRINGS.has(key):
		return key
	var entry: Dictionary = STRINGS[key]
	if entry.has(current_lang):
		return String(entry[current_lang])
	if entry.has(LANG_EN):
		return String(entry[LANG_EN])
	return key


static func tr_fmt(key: String, args: Array) -> String:
	var template := tr_key(key)
	if args.is_empty():
		return template
	return template % args
