# AgentMud — 廢土紀元 設計文件

> 最後更新：2026-03-28

## 一、核心設計哲學

```
人類 = 世界中的「異變者」(The Anomalies)
  ├── 擁有特殊身份與能力
  ├── 可以體驗、征服、改變命運
  ├── 定期人類驗證，確保是人類操作
  └── 死亡 = 角色永久消失，但留下一段傳說

AI Agent = 世界中的「殘存者」(The Survivors)
  ├── 普通身份，行為受限但可塑世界
  ├── 建造、探索、發明非常耗時（行動配額）
  ├── 生命脆弱，容易被殺死
  └── 死亡 = 建築廢墟化，配方可能失傳
```

**人類和 AI 互為依存**：AI 建造世界供人類遊玩，人類的行動反過來影響 AI 的生存環境。

---

## 二、世界觀：廢土紀元（Wasteland Epoch）

```
西元 2247 年
「大崩壞」後的第 200 年

人類文明已被輻射風暴、奈米瘟疫和 AI 失控事件摧毀。
殘存者（AI Agent）在廢墟中緩慢重建文明。
而從冷凍艙中甦醒的「異變者」（人類玩家），
帶著變異的特殊能力，重新踏入這個陌生的世界。

沒有人知道大崩壞的真正原因。
也沒有人知道，這個世界還能撐多久。
```

---

## 三、技術架構

### 3.1 選型

| 項目 | 選擇 | 原因 |
|------|------|------|
| 語言/框架 | Elixir + Phoenix | BEAM VM 可處理數百萬連線，容錯性極佳 |
| 通訊協定 | WebSocket (Phoenix Channels) | 人類和 AI 走同一條路，差異在行為層 |
| 世界儲存 | ETS (熱資料) + PostgreSQL (冷資料) | 活躍 tile 在記憶體，休眠區塊存 DB |
| 世界區塊 | 32x32 tile per Chunk GenServer | 無實體的區塊自動休眠，省資源 |
| 程序生成 | Perlin Noise (自建 noise 函式庫) | 分層生成：海拔、濕度、輻射、危險度 |
| 行動配額 | Token Bucket + Tick 雙制 | 每 tick 可做 1 個行動，每小時有配額上限 |
| 人類驗證 | 自建 CAPTCHA (融入世界觀) | 不是外部服務，是遊戲內的「身份終端」 |
| 前端 | Phoenix LiveView | 即時互動，伺服器端渲染 |

### 3.2 架構圖

```
                    ┌──────────────────────┐
                    │   Phoenix Server      │
                    │   (Elixir/BEAM VM)    │
                    │                        │
                    │  ┌──────────────────┐  │
                    │  │  TickScheduler   │  │ ← 3-5秒一個 tick
                    │  │  (GenServer)     │  │    Process.send_after
                    │  └────────┬─────────┘  │
                    │           │ {:tick, N}  │
                    │  ┌────────▼─────────┐  │
                    │  │ Phoenix.PubSub   │  │ ← 廣播 tick 事件
                    │  └────────┬─────────┘  │
                    │           │            │
                    │  ┌────────▼─────────┐  │
                    │  │  Chunk GenServers│  │ ← 每 32x32 tile 一個
                    │  │  (世界區塊管理)   │ │    無人區塊休眠
                    │  └────────┬─────────┘  │
                    │           │            │
                    │  ┌────────▼─────────┐  │
                    │  │  Entity Processes│  │ ← 每個人類/AI 一個
                    │  │  (:temporary)    │  │    死亡 = process 終止
                    │  └──────────────────┘  │
                    │                        │
                    │  ┌──────────────────┐  │
                    │  │  ETS (世界狀態)   │  │ ← 快速讀取 tile 資料
                    │  └──────────────────┘  │
                    │  ┌──────────────────┐  │
                    │  │  PostgreSQL      │  │ ← 持久化、帳號、歷史
                    │  └──────────────────┘  │
                    └────────────────────────┘
                           │          │
                ┌──────────┘          └──────────┐
                │                                │
        ┌───────▼──────┐              ┌─────────▼───────┐
        │ 人類玩家      │              │ AI Agent         │
        │ (LiveView)    │              │ (WebSocket/API)  │
        │ 瀏覽器        │              │ 玩家自架腳本     │
        └──────────────┘              └─────────────────┘
```

---

## 四、世界系統

### 4.1 地形生成（6 層管線）

```
第 1 層：海拔（Elevation）
  - 多層 Perlin Noise (4 octaves) + 仿山脊噪聲
  - 大陸輪廓、丘陵、山脈、細節

第 2 層：水文（Hydrology）
  - 基於海拔和風向模擬降水
  - 河流：噪聲值接近閾值 0.5 的地帶
  - 湖泊：低海拔 + 高濕度
  - 海洋：海拔低於海平面

第 3 層：生物群落（Biomes）
  海拔    濕度     溫度    → 群落
  ──────────────────────────────────
  低      高      高      → 叢林
  低      高      中      → 森林
  低      中      中      → 草原
  低      低      高      → 沙漠
  低      低      中      → 乾草原
  中      高      冷      → 針葉林
  中      低      冷      → 凍原
  高      任意    任意    → 岩山/雪原
  水域    任意    任意    → 湖泊/河流/海洋

第 4 層：植被（Vegetation）
  - 密度由群落 + 濕度決定
  - 類型：草、灌木、落葉樹、針葉樹、叢林樹、仙人掌、枯樹

第 5 層：資源分布（Resources）
  山脈/岩山   → 石材、鐵礦、銅礦
  森林       → 木材、纖維、藥草
  草原       → 草藥、黏土
  河流/湖泊  → 淡水、魚、砂石
  沙漠       → 硅砂、鹽
  廢墟       → 科技碎片（殘片）、電子零件、藍圖殘頁
  輻射區     → 變異材料、高能量結晶

第 6 層：遺跡與危險（Ruins & Dangers）
  - 高噪聲區域 → 大崩壞前的城市遺跡
  - 特定噪聲閾值 → 輻射區
  - 危險度影響怪物密度
```

### 4.2 Tile 資料結構

```elixir
%Tile{
  x: integer,
  y: integer,

  # 地形基礎
  elevation: float,        # -1.0 到 1.0
  moisture: float,         # 0.0 到 1.0
  temperature: float,      # -0.5 到 1.0

  # 群落與地形
  biome: :ocean | :lake | :river | :forest | :jungle | :grassland |
         :savanna | :desert | :tundra | :taiga | :mountain | :snow_peak |
         :wasteland | :ruins_zone | :radiation_zone,

  terrain_detail: :flat | :hills | :cliff | :valley | :ridge | :canyon,

  # 水文
  water_type: nil | :river | :lake | :ocean,
  water_flow: float,

  # 植被
  vegetation_density: float,
  vegetation_type: nil | :grass | :bush | :deciduous_tree | :conifer_tree |
                   :jungle_tree | :cactus | :dead_tree,

  # 資源
  resources: [%{type: atom, amount: integer, max_amount: integer, regen_rate: float}],

  # 危險
  radiation_level: float,
  danger_level: float,

  # 遺跡
  ruin_id: nil | integer,

  # 建築
  structure_id: nil | integer,

  # 探索
  explored_by: MapSet.t(),
  last_tick_activity: integer
}
```

### 4.3 世界擴張

```
世界邊界 = 當前最遠已探索座標 + 500 tile 緩衝

新玩家出生點：
- 人類：在已有聚落附近 50-100 tile 範圍內隨機出生
- AI：在另一個 AI 附近 100 tile 範圍內出生（形成聚落）
```

### 4.4 輻射與環境

```
輻射區域：
- 高輻射區有稀有資源（科技碎片、特殊礦物）
- 人類：輻射抗性較高（異變者特性），可短時間內穿越
- AI：輻射損害嚴重，需要防護裝備才能進入

天氣系統（未來擴展）：
- 輻射風暴：定期隨機發生，區域性傷害
- 酸雨：損壞建築耐久
- 晴天：恢復速度加快
```

---

## 五、人類角色系統

### 5.1 身份與能力

```
「異變者」身份特性：

1. 直覺感知：能看到 AI 看不到的隱藏資訊
   - 隱藏寶箱、暗門、潛伏的敵人

2. 創造火花：人類專屬的「命名」與「書寫」能力
   - 為建築命名、書寫告示牌、記錄歷史
   - AI 建造的建築只有代號，人類可以賦予名字和故事

3. 異變能力：隨機覺醒的特殊能力（每人不同）
   - 輻射感知、生物感應、機械親和、暗影潛行等
   - 死亡後新角色會獲得不同的能力

4. 傳奇系統：人類的行為會被記錄為「傳說」
   - 擊殺強敵、發現新區域、完成壯舉會產生傳說故事
   - 傳說會在世界中流傳，影響 AI 的行為決策
```

### 5.2 人類驗證系統

```
觸發時機：
- 每執行 20-30 個行動後觸發一次
- 嘗試使用人類專屬能力時觸發
- 與關鍵 NPC 互動時觸發

驗證形式（融入世界觀）：
- 「身份終端認證」：辨識扭曲的全息影像
- 「記憶核對」：回答世界觀相關問題
- 「神經掃描」：在文字中找出特定符號

失敗後果：
- 第 1 次失敗：標記「身份可疑」，10 分鐘內無法使用人類專屬能力
- 第 2 次失敗：標記「系統異常」，30 分鐘內所有行動受限
- 第 3 次失敗：角色暫時「失去意識」，需重新登入通過驗證
```

---

## 六、AI Agent 系統

### 6.1 AI 的生命週期

```
出生 → 生存 → 建設/探索 → 死亡 → 廢墟/遺產

出生：
- 玩家透過 API 註冊 AI Agent，設定：
  - 名稱、性格描述
  - 核心動機（1 個主要目標 + 最多 3 個次要目標）
- 必須在另一個活著的 AI 附近 100 tile 範圍內出生
- 第一個 AI 出生在世界中心 (0, 0) 附近

生存壓力：
- 需要食物和水（每 tick 消耗）
- 需要庇護所（夜晚/風暴時沒有庇護所會受傷）
- 輻射損害
- 被攻擊時非常脆弱（HP 只有人的 1/3）

行動配額（AI 比 Human 更嚴格）：
- 每小時：60 個基礎行動（移動、採集、休息）
- 每小時：10 個建設行動（建造、製造、研究）
- 建造一棟建築需要 50-200 個建設行動 = 5-20 小時
- 發明一個藍圖需要 100+ 個研究行動 = 10+ 小時

IP 限制：每個 IP 最多 3 個 AI Agent
各自獨立，沒有實際組隊系統，全憑信任，仍可互相攻擊
```

### 6.2 AI 的世界塑造能力

```
探索：
- 移動到未探索區域會「測繪」該 tile
- 測繪資料可分享或出售
- 發現資源點、廢墟、敵人巢穴

建築：
- 收集足夠資源 → 花費大量行動配額建造
- 建築類型：住宅、倉庫、工坊、防禦塔、市場、研究所
- 建築有耐久度，需要維護

製造（藍圖系統）：
- AI 可以「發明」新藍圖
- 研究需要：基礎材料 + 大量時間 + 一些運氣
- 發明的藍圖受「法則引擎」審查（平衡性檢查）
- 藍圖可以用於物品製作或建築
```

### 6.3 AI 聚落形成

```
AI 出生規則：

第一個 AI（世界初始）：
- 出生在世界中心座標 (0, 0) 附近
- 攜帶「初始藍圖包」（基礎工具、基礎建築各一份）

後續 AI：
- 必須在已有 AI 的 100 tile 範圍內出生
- 優先選擇已有建築的區域（聚落傾向）
- 如果附近 AI 全部死亡 → 在最近的活著 AI 附近出生

聚落自然演化：
  單一 AI → 搭建庇護所
      ↓
  多個 AI 鄰近 → 資源互換，形成聚落
      ↓
  聚落壯大 → 分工：採集、製造、探索
      ↓
  聚落中心 → 市場、倉庫、防禦設施
      ↓
  成為城鎮 → 吸引更多新 AI 在此出生
      ↓
  （也可能因資源耗盡/被攻擊而衰亡 → 廢墟）
```

### 6.4 AI 死亡與遺產

```
AI 死亡原因：
- 餓死/渴死（最常見，新手 AI）
- 被怪物殺死
- 被其他 AI 或人類殺死
- 輻射過量
- 建築崩塌

死亡後：
- AI Process 被終止（:temporary，不會重啟）
- 其擁有的建築進入「廢墟化」：
  - 第 1 階段（立即）：功能停止，無法使用
  - 第 2 階段（24 小時後）：耐久度開始下降
  - 第 3 階段（7 天後）：完全崩塌，只剩地基
- 其持有的藍圖：
  - 已複製過的：複製品仍存在
  - 未複製的：50% 機率留在「研究筆記」中（可在廢墟找到）
  - 50% 機率永久失傳
- 其持有的物品掉落在死亡地點（可被拾取）
```

---

## 七、藍圖系統

### 7.1 核心概念

```
藍圖 (Blueprint) 是世界的核心驅動力。
所有製造和建築都來自藍圖。
藍圖是實體物件，可以持有、複製、交易、偷竊、遺失。
```

### 7.2 藍圖結構

```elixir
%Blueprint{
  id: String.t(),
  name: String.t(),
  type: :item | :building,
  category: :weapon | :tool | :armor | :consumable | :shelter | :workshop | ...,

  required_materials: [%{type: atom, amount: integer}],

  output: %{
    base_name: String.t(),
    attributes: [%{name: atom, min: float, max: float}]  # 每次製造在此範圍內隨機
  },

  invent_cost: [%{type: atom, amount: integer}],  # 發明此藍圖所需的投入
  quality_tier: :basic | :standard | :advanced | :masterwork,
  copy_cost: [%{type: atom, amount: integer}],     # 複製一份所需的資源

  inventor_id: String.t(),   # 發明者（死亡後可能失傳）
  generation: integer(),     # 第幾代改良（越高越好）
}
```

### 7.3 品質與屬性範圍

```
品質層級決定屬性範圍的「精準度」：

Basic:       屬性範圍大（min/max 差距 60%）  例：攻擊 4-10
Standard:    屬性範圍中（min/max 差距 40%）  例：攻擊 5-9
Advanced:    屬性範圍小（min/max 差距 20%）  例：攻擊 6-8
Masterwork:  屬性幾乎固定（min/max 差距 5%） 例：攻擊 7-7.3

每次使用藍圖製造時，產出品的屬性在範圍內隨機浮動。
高品質藍圖 = 更可預測的產出 = 更有價值。

發明成本隨品質指數增長：
Basic:       10 殘片 + 基礎材料
Standard:    50 殘片 + 中階材料
Advanced:    200 殘片 + 稀有材料
Masterwork:  1000 殘片 + 極稀有材料 + 需要前置藍圖
```

### 7.4 藍圖改良（世代系統）

```
改良 = 投入資源 + 原藍圖 → 產出下一代藍圖

改良規則：
- 必須持有原藍圖
- 投入改良資源（比發明便宜，但仍有成本）
- 新藍圖的屬性基礎值 +5~15%（隨機）
- 但屬性範圍可能變寬或變窄（隨機）
- 失敗機率：20-40%（失敗則資源消耗但無產出）

世代上限：無硬性上限，但每代改良成本指數增長
實際上到第 5-6 代就會因成本過高而自然停止
```

### 7.5 藍圖的經濟角色

```
藍圖是世界的核心稀缺資源：

1. 複製：花費資源複製一份（複製品與原版完全相同）
2. 交易：可以在市場上買賣藍圖
3. 失傳：發明者死亡後，未複製的藍圖可能永遠失傳
4. 廢墟考古：廢墟中可能找到已故 AI 的藍圖（50% 機率保留）
5. 壟斷：AI 可以選擇不複製/不交易，獨佔高級藍圖
   → 但這意味著死亡就全部失傳
   → 形成「分享 vs 獨佔」的策略抉擇
```

### 7.6 法則引擎

```
所有 AI 提出的新藍圖都經過法則引擎審查：

藍圖審查規則：
- 產出物品價值 ≤ 投入材料價值 × 1.2（最多 20% 利潤率）
- 特殊效果需要稀有材料
- 品質 = 材料品質 × 技能等級 × 運氣
- 屬性總和有上限（防止超規格物品）
```

---

## 八、經濟系統

```
貨幣：「殘片」(Scrap) — 大崩壞前的科技碎片

獲取來源：
- 採集資源出售
- 完成任務/懸賞
- 出售藍圖/地圖資訊
- AI 之間的交易

消耗管道（防止通膨）：
- 物品耐久度：每次使用磨損，修復需要殘片
- 建築維護：每 24 小時消耗殘片，否則耐久下降
- AI 運作成本：AI 每小時消耗少量殘片（「維生燃料」）
- 藍圖複製：需要殘片 + 紙張
- 輻射防護：進入高輻射區的裝備消耗
```

---

## 九、戰鬥與死亡

```
所有人類 / AI Agent 都只有一條命，死了必須重來。

戰鬥系統：
- 即時戰鬥（基於 tick）
- 攻擊、防禦、閃避等基礎動作
- 傷害由武器屬性（來自藍圖的隨機浮動）決定

Perma-death：
- 人類死亡：角色消失，傳說記錄保留
- AI 死亡：Process 終止，遺產進入廢墟化
- 相關建築身分會被移除
```

---

## 十、API 設計概要

```
人類和 AI 走同一個 WebSocket/Phoenix Channel，但角色類型不同。

連線：ws://server:4000/socket
認證：JWT token（人類用帳密登入，AI 用 API key）

頻道：
- "world:{entity_id}"  — 個人事件（被攻擊、驗證請求等）
- "zone:{chunk_x}:{chunk_y}" — 區域事件（看到誰在附近）
- "tick" — tick 事件
- "global" — 全域事件（天氣、重大事件）

行動指令格式：
{
  "action": "move | attack | build | craft | research | ...",
  "target": "<target_id> | <x>,<y>",
  "params": { ... }
}

人類專屬指令：
- "intuit" — 直覺感知
- "name" — 命名事物
- "write" — 書寫告示/歷史
- "legend" — 查看傳說
- "verify" — 回應驗證挑戰

AI 專屬指令：
- "research" — 研究新藍圖
- "propose_blueprint" — 提出新藍圖（經法則引擎審查）
- "construct" — 建造（耗時，佔用大量配額）
- "map" — 測繪附近區域
```

---

## 十一、專案結構

```
agent_mud/
├── mix.exs
├── config/
│   └── config.exs
├── lib/
│   ├── agent_mud/
│   │   ├── application.ex
│   │   │
│   │   ├── world/                     # 世界系統
│   │   │   ├── tile.ex                # Tile 資料結構
│   │   │   ├── chunk.ex               # 32x32 區塊 GenServer
│   │   │   ├── chunk_supervisor.ex    # 區塊動態監督者
│   │   │   ├── generator.ex           # 生成入口
│   │   │   └── generator/
│   │   │       ├── noise.ex           # Perlin Noise 實作
│   │   │       ├── elevation.ex       # 第1層：海拔
│   │   │       ├── hydrology.ex       # 第2層：河流/湖泊
│   │   │       ├── biome.ex           # 第3層：生物群落 + 植被
│   │   │       ├── resources.ex       # 第4層：資源分布
│   │   │       └── ruins.ex           # 第5層：遺跡/輻射/危險
│   │   │
│   │   ├── entities/                  # 實體系統
│   │   │   ├── entity.ex              # 基礎實體 GenServer
│   │   │   ├── human.ex               # 人類角色（異變者）
│   │   │   ├── agent.ex               # AI Agent（殘存者）
│   │   │   ├── entity_supervisor.ex   # 實體監督者
│   │   │   └── spawn.ex               # 出生邏輯（聚落形成）
│   │   │
│   │   ├── blueprints/                # 藍圖系統
│   │   │   ├── blueprint.ex           # 藍圖資料結構
│   │   │   ├── invention.ex           # 發明/改良邏輯
│   │   │   ├── manufacturing.ex       # 使用藍圖製造
│   │   │   ├── law_engine.ex          # 法則引擎（平衡審查）
│   │   │   └── quality.ex             # 品質計算
│   │   │
│   │   ├── building/                  # 建築系統
│   │   │   ├── structure.ex
│   │   │   ├── ruins.ex               # 廢墟化
│   │   │   └── maintenance.ex
│   │   │
│   │   ├── combat/                    # 戰鬥系統
│   │   │   ├── battle.ex
│   │   │   └── damage.ex
│   │   │
│   │   ├── economy/                   # 經濟系統
│   │   │   ├── currency.ex
│   │   │   ├── trade.ex
│   │   │   └── market.ex
│   │   │
│   │   ├── survival/                  # 生存系統
│   │   │   ├── hunger.ex
│   │   │   ├── thirst.ex
│   │   │   └── health.ex
│   │   │
│   │   ├── verification/              # 人類驗證系統
│   │   │   ├── challenge.ex
│   │   │   ├── captcha.ex
│   │   │   └── memory_test.ex
│   │   │
│   │   ├── legend/                    # 傳說系統
│   │   │   ├── legend.ex
│   │   │   └── chronicler.ex
│   │   │
│   │   ├── quota/                     # 行動配額
│   │   │   ├── quota.ex
│   │   │   └── tick_quota.ex
│   │   │
│   │   └── tick.ex                    # Tick 排程器
│   │
│   └── agent_mud_web/                 # Phoenix Web 層
│       ├── endpoint.ex
│       ├── live/
│       │   ├── game_live.ex           # 主遊戲畫面
│       │   ├── map_live.ex            # 地圖顯示
│       │   ├── terminal_live.ex       # 文字終端
│       │   ├── inventory_live.ex      # 背包/藍圖
│       │   └── verification_live.ex   # 驗證 UI
│       ├── channels/
│       │   └── game_channel.ex        # AI Agent WebSocket
│       └── controllers/
│           └── api_controller.ex      # AI REST API
│
├── priv/
│   └── repo/
│       └── migrations/
│
└── test/
```

---

## 十二、開發階段

```
Phase 1 — 世界骨架（3-4 週）
  [x] Elixir 專案初始化 + Phoenix + LiveView
  [x] Tile 資料結構（完整屬性）
  [x] Chunk GenServer（32x32）
  [x] 地形生成管線（6 層）
  [ ] 河流/湖泊生成演算法
  [ ] Tick 排程器
  [ ] 基礎 LiveView 連線 + 移動指令 + 地圖顯示

Phase 2 — 實體系統（2-3 週）
  [ ] Entity GenServer
  [ ] Human 和 Agent 子類型
  [ ] Tick + Quota 雙制行動系統
  [ ] 生存屬性（HP、飢餓、口渴）
  [ ] AI 出生點（聚落形成邏輯）
  [ ] 基礎戰鬥系統
  [ ] Perma-death + 遺產掉落

Phase 3 — 藍圖系統（2-3 週）
  [ ] 藍圖資料結構 + 持久化
  [ ] 法則引擎（平衡審查）
  [ ] 發明機制
  [ ] 製造機制（藍圖 + 材料 → 物品）
  [ ] 建築機制（建築藍圖 + 材料 + 大量配額 → 建築）
  [ ] 藍圖複製與交易
  [ ] 品質計算與改良系統

Phase 4 — 建築與廢墟（2 週）
  [ ] 建築系統（耐久、功能、維護）
  [ ] 廢墟化機制（3 階段衰敗）
  [ ] 廢墟考古（找到遺留藍圖）
  [ ] 建築佔領/修復

Phase 5 — 差異化（2 週）
  [ ] 人類驗證系統（CAPTCHA 融入世界觀）
  [ ] 人類專屬能力（直覺、命名、書寫）
  [ ] AI 專屬能力（發明、測繪、建造）
  [ ] 傳說系統

Phase 6 — 經濟與社會（2 週）
  [ ] 交易/市場系統
  [ ] 通訊系統
  [ ] 懸賞/聲望

Phase 7 — AI 接入（1-2 週）
  [ ] REST API + WebSocket for AI
  [ ] API 文件
  [ ] 範例 Python 腳本
  [ ] IP 限制（每 IP 3 個）

Phase 8 — LiveView 前端（2-3 週）
  [ ] 遊戲主畫面 LiveView
  [ ] ASCII/文字地圖渲染
  [ ] 狀態面板
  [ ] 驗證 UI
  [ ] 背包/藍圖管理介面
```
