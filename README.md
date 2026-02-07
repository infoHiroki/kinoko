# kinoko

菌糸ネットワーク型マルチエージェントシステム。

Claude Code CLI の複数インスタンスを tmux 上で並列稼働させ、指揮官エージェント（霊芝）がタスクを分解・配分し、4体のワーカーエージェントが並列実行する。

## アーキテクチャ

```
          ユーザー
            │
            ▼ (自然言語で指示)
      ┌───────────┐
      │   霊芝    │  指揮官 (Opus)
      │  reishi   │  タスク分解・進捗管理
      └─────┬─────┘
            │ タスク配分 (ファイル書き込み + send-keys)
            ▼
  ┌──────────┬──────────┐
  │   beni   │   cord   │  ワーカー上段
  │  [Opus]  │  [Opus]  │
  ├──────────┼──────────┤
  │   mata   │  enoki   │  ワーカー下段
  │ [Sonnet] │ [Sonnet] │
  └──────────┴──────────┘
```

通信はすべてファイル書き込み + tmux send-keys によるイベント駆動で行われる。ポーリングは一切行わない。

## 前提条件

- **tmux** 3.4 以上（`pane-colours` 機能を使用）
- **Claude Code CLI** (`npm install -g @anthropic-ai/claude-code`)
- **Anthropic API キー**（環境変数 `ANTHROPIC_API_KEY` に設定）
- **OS**: macOS / Linux

## インストール・起動

```bash
git clone https://github.com/infoHiroki/kinoko.git
cd kinoko
./deploy.sh          # 起動（既存セッションがあれば接続）
./deploy.sh --clean  # キューをリセットして起動
./deploy.sh --kill   # セッションを停止
```

起動すると tmux セッション `kinoko` が作成され、5つのペインにそれぞれ Claude Code インスタンスが立ち上がる。

## 使い方

1. 霊芝（下部の全幅ペイン）に自然言語で指示を送る
2. 霊芝がタスクを分解し、適切なワーカーに配分する
3. 各ワーカーが並列でタスクを実行し、完了を霊芝に報告する
4. `dashboard.md` で全体の進捗を確認できる

## カスタマイズ

### モデル設定

`deploy.sh` 冒頭の変数で各エージェントのモデルを変更できる。

```bash
MODEL_BENI="opus"       # ベニテングタケ
MODEL_CORD="opus"       # 冬虫夏草
MODEL_MATA="sonnet"     # マタンゴ
MODEL_ENOK="sonnet"     # エノキ
MODEL_REISHI="opus"     # 霊芝
```

### 権限スキップ

`deploy.sh` の `SKIP_PERMISSIONS` 変数で `--dangerously-skip-permissions` フラグの付与を制御できる。

```bash
SKIP_PERMISSIONS=false   # デフォルト: 権限確認あり
SKIP_PERMISSIONS=true    # 全ツール呼び出しが確認なしで実行される（自己責任）
```

エージェント間の send-keys 通信を自動化するには `true` が必要だが、すべてのツール呼び出しが無確認で実行される点に注意すること。

### スピナー動詞

`examples/spinner-verbs.json` にカスタムスピナー動詞のサンプルがある。使用するには `.claude/settings.json` にコピーする。

```bash
cp examples/spinner-verbs.json .claude/settings.json
```

## ファイル構成

```
kinoko/
├── CLAUDE.md                # 全エージェント共通の設定・ルール
├── deploy.sh                # 起動スクリプト
├── dashboard.md             # 進捗ダッシュボード（霊芝が更新）
├── instructions/
│   ├── reishi.md            # 霊芝の行動ルール
│   └── worker.md            # ワーカー共通ルール
├── queue/
│   ├── command.md           # ユーザー → 霊芝
│   ├── tasks/
│   │   ├── beni.md          # 霊芝 → ベニテングタケ
│   │   ├── cordyceps.md     # 霊芝 → 冬虫夏草
│   │   ├── matango.md       # 霊芝 → マタンゴ
│   │   └── enoki.md         # 霊芝 → エノキ
│   └── reports/
│       ├── beni.md          # ベニテングタケ → 霊芝
│       ├── cordyceps.md     # 冬虫夏草 → 霊芝
│       ├── matango.md       # マタンゴ → 霊芝
│       └── enoki.md         # エノキ → 霊芝
└── examples/
    └── spinner-verbs.json   # スピナー動詞サンプル
```

## 既知の制限事項

- **macOS / Linux のみ対応**（Windows は未対応）
- **tmux 3.4 以上が必要**（`pane-colours` によるカラー再定義機能を使用するため）
- **API 使用量に注意**: 5つの Claude インスタンスが並列稼働するため、API コストが通常の数倍になる

## ライセンス

MIT
