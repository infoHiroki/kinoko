# CLAUDE.md - kinoko 菌糸ネットワーク型マルチエージェントシステム

## システム概要

菌糸ネットワークをモデルにした2層マルチエージェントシステム。
霊芝（指揮官）がタスクを分解し、4体のワーカーが並列実行する。

## アーキテクチャ

```
        ユーザー
          │
          ▼ (send-keys)
    ┌──────────┐
    │  霊芝    │  指揮官 (Opus)
    │ (reishi) │  タスク分解・進捗管理・ダッシュボード更新
    │ Index 4  │
    └────┬─────┘
         │ queue/tasks/{worker}.md + send-keys
         ▼
    ┌──────────┬──────────┐
    │ beni (0) │ cord (2) │  ワーカー上段
    ├──────────┼──────────┤
    │ mata (1) │ enok (3) │  ワーカー下段
    └──────────┴──────────┘
```

**重要: tmux はペインインデックスを位置ベース（上→下、左列→右列）で振る。**
**send-keys は必ず `@agent_id` でペインを特定すること（後述）。**

| 役割 | 名前 | Index | モデル | 性格 |
|------|------|-------|--------|------|
| ワーカー1 | ベニテングタケ (beni) | 0 | Opus | サイケデリック。創造的な実装 |
| ワーカー2 | マタンゴ (matango) | 1 | Sonnet | ホラー映画の菌。増殖して処理 |
| ワーカー3 | 冬虫夏草 (cordyceps) | 2 | Opus | 寄生菌。容赦なく侵食する実行力 |
| ワーカー4 | エノキ (enoki) | 3 | Sonnet | 細くて集団。軽量タスクを素早く |
| 指揮官 | 霊芝 (reishi) | 4 | Opus | 賢者。タスク分解・進捗管理 |

## ファイル構成

```
kinoko/
├── CLAUDE.md              # このファイル（全エージェント自動読み込み）
├── instructions/
│   ├── reishi.md          # 霊芝の行動ルール
│   └── worker.md          # ワーカー共通ルール
├── queue/
│   ├── command.md         # ユーザー → 霊芝
│   ├── tasks/
│   │   ├── beni.md        # 霊芝 → ベニテングタケ
│   │   ├── cordyceps.md   # 霊芝 → 冬虫夏草
│   │   ├── matango.md     # 霊芝 → マタンゴ
│   │   └── enoki.md       # 霊芝 → エノキ
│   └── reports/
│       ├── beni.md        # ベニテングタケ → 霊芝
│       ├── cordyceps.md   # 冬虫夏草 → 霊芝
│       ├── matango.md     # マタンゴ → 霊芝
│       └── enoki.md       # エノキ → 霊芝
├── dashboard.md           # 進捗ダッシュボード（霊芝が更新）
├── deploy.sh              # 起動スクリプト
└── README.md
```

## 通信プロトコル

### 基本原則
- **イベント駆動**: ファイル書き込み + send-keys で起こす（ポーリング禁止）
- **通信形式**: Markdown（YAML不使用、シンプルに）
- **指令は下へ、報告は上へ**: 霊芝→ワーカー（タスク）、ワーカー→霊芝（報告）

### 通信フロー

```
ユーザー → 霊芝（send-keys で直接指示）
  ↓ タスク分解
霊芝 → queue/tasks/{worker}.md に書き込み + send-keys で起こす
  ↓ 実行
ワーカー → queue/reports/{worker}.md に書き込み + send-keys で報告
  ↓ 集約
霊芝 → dashboard.md 更新
```

### send-keys ルール（重要）

**ペインの特定方法: `@agent_id` を使う（インデックスは使わない）**

tmux のペインインデックスは位置ベースで再割り当てされるため不安定。
各ペインに設定された `@agent_id` でペインを特定する:

```bash
# ペインIDを @agent_id から引く関数（全エージェントで使用可能）
get_pane() {
  tmux list-panes -t kinoko:0 -F '#{pane_id} #{@agent_id}' | grep " $1$" | cut -d' ' -f1
}

# 使用例
PANE=$(get_pane matango)
tmux send-keys -t "$PANE" 'タスクを確認してください'
tmux send-keys -t "$PANE" Enter
```

**必ず2回に分けて送信する:**

```bash
# ✅ 正しい（2回に分ける）
PANE=$(get_pane beni)
tmux send-keys -t "$PANE" 'タスクを確認してください'
tmux send-keys -t "$PANE" Enter

# ❌ 間違い（1回で送る）
tmux send-keys -t "$PANE" 'タスクを確認してください' Enter

# ❌ 間違い（インデックスで指定する — 位置で変わるため不安定）
tmux send-keys -t kinoko:0.2 'タスクを確認してください'
```

**理由**: 1回で送ると Enter が権限プロンプトに吸われる場合がある。

### 複数ワーカーへの送信

2秒間隔を空ける:
```bash
PANE_MATA=$(get_pane matango)
tmux send-keys -t "$PANE_MATA" 'タスクを確認してください'
tmux send-keys -t "$PANE_MATA" Enter
sleep 2
PANE_ENOK=$(get_pane enoki)
tmux send-keys -t "$PANE_ENOK" 'タスクを確認してください'
tmux send-keys -t "$PANE_ENOK" Enter
```

**理由**: 高速送信はバッファ溢れでメッセージが失われる。

## 禁止事項

### 全エージェント共通
- **ポーリング禁止**: ファイルを定期的に監視しない。send-keys で起こされるまで待つ
- **権限外操作禁止**: 自分の役割外のファイルを書き換えない

### 霊芝
- **自己実行禁止**: タスクを自分で実行しない。必ずワーカーに委任する
- **ただし**: ワーカーに委任するまでもない小さなタスク（ファイル1つの軽微な修正等）は例外

### ワーカー
- **ユーザーへの直接連絡禁止**: 報告は必ず霊芝経由
- **他ワーカーのタスクファイル操作禁止**: 自分のファイルのみ読み書きする
- **霊芝への send-keys 後の待機禁止**: 報告を書いて send-keys したら次の指示を待つ

## タスクファイル形式

### queue/tasks/{worker}.md

```markdown
# タスク

- **タスクID**: task_001
- **元コマンド**: cmd_001
- **プロジェクト**: project_name
- **対象パス**: /path/to/target
- **状態**: assigned

## 内容

具体的な作業内容をここに記述する。

## 備考

補足情報があればここに記述する。
```

### queue/reports/{worker}.md

```markdown
# 報告

- **ワーカー**: beni
- **タスクID**: task_001
- **状態**: done

## 結果

作業結果の要約。

## 変更ファイル

- /path/to/file1
- /path/to/file2

## 備考

特記事項があればここに記述する。
```

## ダッシュボード（dashboard.md）

霊芝のみが更新する。ワーカーは読み取り専用。

セクション:
- **要対応** - ユーザーの判断が必要な事項
- **進行中** - 現在実行中のタスク
- **完了** - 完了したタスク
- **待機中** - ブロックされているタスク

## セッション起動

```bash
./deploy.sh          # 通常起動
./deploy.sh --clean  # キューをリセットして起動
```

## コンパクション回復

コンテキストが圧縮された場合:
1. CLAUDE.md は自動読み込み済み（このファイル）
2. 自分の instructions を再読する
3. 霊芝: queue/command.md + 全 reports を確認
4. ワーカー: 自分の queue/tasks/{name}.md を確認
5. dashboard.md で全体状況を把握
6. 作業を再開する
