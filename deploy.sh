#!/usr/bin/env bash
# kinoko - 菌糸ネットワーク型マルチエージェントシステム 起動スクリプト
# Usage: ./deploy.sh [--clean]

set -euo pipefail

SESSION="kinoko"
KINOKO_DIR="$(cd "$(dirname "$0")" && pwd)"
CLEAN=false

# ═══════════════════════════════════════════════════════════════
# エージェント設定（カスタマイズはここを変更）
# ═══════════════════════════════════════════════════════════════
MODEL_BENI="opus"
MODEL_CORD="opus"
MODEL_MATA="sonnet"
MODEL_ENOK="sonnet"
MODEL_REISHI="opus"
SKIP_PERMISSIONS=false   # true で --dangerously-skip-permissions 付与

# ═══════════════════════════════════════════════════════════════
# 色付きログ関数
# ═══════════════════════════════════════════════════════════════
C_RED="\033[1;31m"
C_GREEN="\033[1;32m"
C_YELLOW="\033[1;33m"
C_CYAN="\033[1;36m"
C_MAGENTA="\033[1;35m"
C_WHITE="\033[1;37m"
C_DIM="\033[2m"
C_RESET="\033[0m"

log_spore() { echo -e "  ${C_CYAN}【胞】${C_RESET} $1"; }
log_mycel() { echo -e "  ${C_GREEN}【菌】${C_RESET} $1"; }
log_fruit() { echo -e "  ${C_YELLOW}【茸】${C_RESET} $1"; }
log_done()  { echo -e "  ${C_GREEN}【成】${C_RESET} $1"; }
log_warn()  { echo -e "  ${C_RED}【警】${C_RESET} $1"; }

# ═══════════════════════════════════════════════════════════════
# 起動バナー表示
# ═══════════════════════════════════════════════════════════════
show_banner() {
    clear
    echo ""
    echo -e "${C_GREEN}  ┌─────────────────────────────────────────────────┐${C_RESET}"
    echo -e "${C_GREEN}  │${C_RESET}  ${C_WHITE}🍄 kinoko${C_RESET}  ${C_DIM}菌糸ネットワーク型マルチエージェント${C_RESET}  ${C_GREEN}│${C_RESET}"
    echo -e "${C_GREEN}  └─────────────────────────────────────────────────┘${C_RESET}"
    echo ""
}

# ═══════════════════════════════════════════════════════════════
# ネットワーク図表示
# ═══════════════════════════════════════════════════════════════
show_network() {
    echo ""
    echo -e "  ${C_DIM}地下ネットワーク構築中...${C_RESET}"
    echo ""
    echo -e "     ${C_RED}beni${C_RESET} ──────┐          ┌────── ${C_MAGENTA}cord${C_RESET}"
    echo -e "     ${C_DIM}[${MODEL_BENI^}]${C_RESET}     │          │     ${C_DIM}[${MODEL_CORD^}]${C_RESET}"
    echo -e "                ├──────────┤"
    echo -e "     ${C_YELLOW}mata${C_RESET} ──────┤ ${C_GREEN} reishi ${C_RESET}├────── ${C_CYAN}enoki${C_RESET}"
    echo -e "     ${C_DIM}[${MODEL_MATA^}]${C_RESET}   │ ${C_DIM} [${MODEL_REISHI^}] ${C_RESET} │   ${C_DIM}[${MODEL_ENOK^}]${C_RESET}"
    echo -e "                └──────────┘"
    echo ""
}

# ═══════════════════════════════════════════════════════════════
# 接続確認表示
# ═══════════════════════════════════════════════════════════════
show_connection() {
    echo -ne "  ${C_DIM}菌糸接続...${C_RESET} "
    for agent in beni cord mata enoki reishi; do
        sleep 0.3
        echo -ne "${C_GREEN}${agent}${C_RESET} ${C_GREEN}✓${C_RESET} "
    done
    echo ""
    echo ""
    echo -e "  ${C_GREEN}✅ 全菌接続完了。地下ネットワーク稼働中。${C_RESET}"
    echo ""
}

# --- オプション解析 ---
while [[ $# -gt 0 ]]; do
    case $1 in
        -c|--clean)
            CLEAN=true
            shift
            ;;
        -k|--kill)
            if tmux has-session -t "$SESSION" 2>/dev/null; then
                echo "🍄 kinoko 停止..."
                tmux kill-session -t "$SESSION"
                echo "  セッションを終了しました"
            else
                echo "🍄 kinoko は起動していません"
            fi
            exit 0
            ;;
        -h|--help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  -c, --clean    キューをリセットして起動"
            echo "  -k, --kill     セッションを終了"
            echo "  -h, --help     このヘルプを表示"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# --- Step 0: 既存セッションがあれば接続して終了 ---
if [ "$CLEAN" = false ] && tmux has-session -t "$SESSION" 2>/dev/null; then
    echo "🍄 既存セッションに接続します..."
    exec tmux attach-session -t "$SESSION"
fi

# ═══════════════════════════════════════════════════════════════
# 起動シーケンス開始
# ═══════════════════════════════════════════════════════════════
show_banner

# --- Step 1: 既存セッションを終了 ---
if tmux has-session -t "$SESSION" 2>/dev/null; then
    log_spore "既存コロニーを分解中..."
    tmux kill-session -t "$SESSION"
fi

# --- Step 2: キューリセット（--clean時のみ） ---
if [ "$CLEAN" = true ]; then
    # バックアップ（dashboard.mdに内容がある場合のみ）
    if [ -f "$KINOKO_DIR/dashboard.md" ] && ! grep -q "^なし$" "$KINOKO_DIR/dashboard.md" 2>/dev/null || \
       find "$KINOKO_DIR/queue/tasks" -name "*.md" -exec grep -l "状態: assigned\|状態: done" {} + 2>/dev/null | grep -q .; then
        BACKUP_DIR="$KINOKO_DIR/logs/$(date +%Y-%m-%d-%H%M)"
        log_spore "前回の記録をバックアップ → $BACKUP_DIR"
        mkdir -p "$BACKUP_DIR"
        cp "$KINOKO_DIR/dashboard.md" "$BACKUP_DIR/" 2>/dev/null || true
        cp -r "$KINOKO_DIR/queue" "$BACKUP_DIR/" 2>/dev/null || true
    fi

    log_spore "キューをリセット..."

    # タスクファイル初期化
    for worker in beni cordyceps matango enoki; do
        cat > "$KINOKO_DIR/queue/tasks/$worker.md" << 'TASK_EOF'
# タスク

状態: idle

タスクなし。霊芝からの指示を待機中。
TASK_EOF
    done

    # 報告ファイル初期化
    for worker in beni cordyceps matango enoki; do
        cat > "$KINOKO_DIR/queue/reports/$worker.md" << 'REPORT_EOF'
# 報告

状態: idle

報告なし。
REPORT_EOF
    done

    # コマンドファイル初期化
    cat > "$KINOKO_DIR/queue/command.md" << 'CMD_EOF'
# コマンドキュー

コマンドなし。
CMD_EOF

    # ダッシュボード初期化
    cat > "$KINOKO_DIR/dashboard.md" << 'DASH_EOF'
# kinoko ダッシュボード

## 🚨 要対応

なし

## 🔄 進行中

なし

## ✅ 完了

なし

## ⏸️ 待機中

なし
DASH_EOF

    log_done "キューリセット完了"
fi

# --- Step 3: tmux確認 ---
if ! command -v tmux &> /dev/null; then
    log_warn "tmux がインストールされていません (brew install tmux)"
    exit 1
fi

# --- Step 4: tmuxセッション作成 ---
log_mycel "菌床を準備中..."

# ペインIDを取得するヘルパー（最後に作られたペインのID）
# list-panesはインデックス順（位置ベース）で出力するため、tail -1では不正確。
# ペインIDの数値部分(%N)でソートし、最大値=最新ペインを取得する。
get_newest_pane_id() {
    tmux list-panes -t "$SESSION" -F '#{pane_id}' | sort -t '%' -k2 -n | tail -1
}

# セッション作成（Pane 0: ベニテングタケ）
tmux new-session -d -s "$SESSION" -c "$KINOKO_DIR" -x 220 -y 65
PANE_BENI=$(get_newest_pane_id)

# 冬虫夏草（ベニの右に分割）
tmux split-window -h -t "$PANE_BENI" -c "$KINOKO_DIR"
PANE_CORD=$(get_newest_pane_id)

# マタンゴ（ベニの下に分割）
tmux split-window -v -t "$PANE_BENI" -c "$KINOKO_DIR"
PANE_MATA=$(get_newest_pane_id)

# エノキ（冬虫夏草の下に分割）
tmux split-window -v -t "$PANE_CORD" -c "$KINOKO_DIR"
PANE_ENOK=$(get_newest_pane_id)

# 霊芝（下部全幅で分割、高さ40%）
tmux split-window -v -f -t "$PANE_BENI" -c "$KINOKO_DIR" -p 40
PANE_REISHI=$(get_newest_pane_id)

log_done "菌床構築完了"

# --- Step 5: エージェントID設定 ---
log_mycel "菌糸ネットワーク展開中..."

tmux set-option -p -t "$PANE_BENI" @agent_id "beni"
tmux set-option -p -t "$PANE_CORD" @agent_id "cordyceps"
tmux set-option -p -t "$PANE_MATA" @agent_id "matango"
tmux set-option -p -t "$PANE_ENOK" @agent_id "enoki"
tmux set-option -p -t "$PANE_REISHI" @agent_id "reishi"

# ペインボーダー表示（視認性のため明るい色を指定）
tmux set-option -t "$SESSION" pane-border-status top
tmux set-option -t "$SESSION" pane-border-style "fg=colour240"
tmux set-option -t "$SESSION" pane-active-border-style "fg=colour214"
tmux set-option -t "$SESSION" pane-border-format " #[fg=colour48,bold]#{@agent_id}#[default] "

# ANSIカラー0（黒）をグレーに再定義（ダークモードでの黒文字問題対策）
for _pane in "$PANE_BENI" "$PANE_CORD" "$PANE_MATA" "$PANE_ENOK" "$PANE_REISHI"; do
    tmux set-option -p -t "$_pane" 'pane-colours[0]' 'colour240'
done

# ネットワーク図を表示
show_network

# --- Step 6: Claude Code起動 ---
log_fruit "Claude Code を召喚中..."

build_claude_cmd() {
    local model="$1"
    local cmd="claude --model $model"
    if [ "$SKIP_PERMISSIONS" = true ]; then
        cmd="$cmd --dangerously-skip-permissions"
    fi
    echo "$cmd"
}

tmux send-keys -t "$PANE_BENI" "$(build_claude_cmd "$MODEL_BENI")" Enter
sleep 2
tmux send-keys -t "$PANE_CORD" "$(build_claude_cmd "$MODEL_CORD")" Enter
sleep 2
tmux send-keys -t "$PANE_MATA" "$(build_claude_cmd "$MODEL_MATA")" Enter
sleep 2
tmux send-keys -t "$PANE_ENOK" "$(build_claude_cmd "$MODEL_ENOK")" Enter
sleep 2
tmux send-keys -t "$PANE_REISHI" "$(build_claude_cmd "$MODEL_REISHI")" Enter
sleep 2

# --- Step 7: 指示読み込み ---
log_fruit "指示書を伝達中..."

# Claude Codeの起動を待つ
echo -e "  ${C_DIM}⏳ Claude Code 起動待ち（15秒）...${C_RESET}"
sleep 15

# ベニテングタケに指示
tmux send-keys -t "$PANE_BENI" 'instructions/worker.md を読んで役割を理解せよ。汝はベニテングタケ（beni）である。'
tmux send-keys -t "$PANE_BENI" Enter
sleep 2

# 冬虫夏草に指示
tmux send-keys -t "$PANE_CORD" 'instructions/worker.md を読んで役割を理解せよ。汝は冬虫夏草（cordyceps）である。'
tmux send-keys -t "$PANE_CORD" Enter
sleep 2

# マタンゴに指示
tmux send-keys -t "$PANE_MATA" 'instructions/worker.md を読んで役割を理解せよ。汝はマタンゴ（matango）である。'
tmux send-keys -t "$PANE_MATA" Enter
sleep 2

# エノキに指示
tmux send-keys -t "$PANE_ENOK" 'instructions/worker.md を読んで役割を理解せよ。汝はエノキ（enoki）である。'
tmux send-keys -t "$PANE_ENOK" Enter
sleep 2

# 霊芝に指示
tmux send-keys -t "$PANE_REISHI" 'instructions/reishi.md を読んで役割を理解せよ。汝は霊芝である。'
tmux send-keys -t "$PANE_REISHI" Enter

# --- Step 8: 完了 ---
show_connection

echo -e "  ${C_DIM}使い方: 霊芝ペインに指示を送る${C_RESET}"
echo ""

# --- Step 9: セッションに接続 ---
exec tmux attach-session -t "$SESSION"
