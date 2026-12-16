# 初期設定
source ~/shell/functions.sh

# Set up the prompt

# 仮想環境下で上書きしてほしくないので 手動で設定
# prompt adam1

setopt histignorealldups sharehistory
setopt interactivecomments

# Use emacs keybindings even if our EDITOR is set to vi
bindkey -e

# Keep 100000 lines of history within the shell and save it to ~/.zsh_history:
HISTSIZE=100000
SAVEHIST=100000
setopt append_history
setopt share_history
setopt hist_ignore_all_dups
setopt hist_reduce_blanks
setopt no_beep
setopt AUTO_CD
HISTFILE=~/.zsh_history

# Use modern completion system
autoload -Uz compinit
compinit -i
# autocompleteと競合するのでbrew以外の環境下で実行
# if [[ ${OSTYPE} == "darwin"* ]]; then
#     source ~/.zsh/autocomplete.zsh
# else
#     autoload -Uz compinit
#     compinit
# fi

# autoload colors
# colors

zstyle ':completion:*' auto-description 'specify: %d'
zstyle ':completion:*' completer _expand _complete _correct _approximate
zstyle ':completion:*' format 'Completing %d'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' menu select=2
if ! is_command_exists "dircolors"; then
    if is_command_exists "brew"; then
        # https://qiita.com/y_310/items/101ef023124072b9c73f
        brew install coreutils
    fi
fi
eval "$(dircolors -b)"
zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' list-prompt %SAt %p: Hit TAB for more, or the character to insert%s
zstyle ':completion:*' list-separator '-->'
zstyle ':completion:*:manuals' separate-sections true
zstyle ':completion:*' matcher-list '' 'm:{a-z}={A-Z}' 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=* l:|=*'
zstyle ':completion:*' menu select=long
zstyle ':completion:*' select-prompt %SScrolling active: current selection at %p%s
zstyle ':completion:*' use-compctl false
zstyle ':completion:*' verbose true

# taskコマンドがあれば補完を有効にする
if is_command_exists "task"; then
    eval "$(task --completion zsh)"
fi

# uvコマンドがあれば補完を有効にする
if is_command_exists "uv"; then
    eval "$(uv generate-shell-completion zsh)"
fi

if is_command_exists "hermes"; then
    eval "$(hermes completion zsh)"
fi

if is_command_exists "agentsb"; then
    source <(agentsb completion zsh)
fi

zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,%cpu,tty,cputime,cmd'

# 今までに移動したことがあるディレクトリを記録
# cdr
if [[ -n $(echo ${^fpath}/chpwd_recent_dirs(N)) && -n $(echo ${^fpath}/cdr(N)) ]]; then
    autoload -Uz chpwd_recent_dirs cdr add-zsh-hook
    add-zsh-hook chpwd chpwd_recent_dirs
    zstyle ':completion:*' recent-dirs-insert both
    zstyle ':chpwd:*' recent-dirs-default true
    zstyle ':chpwd:*' recent-dirs-max 1000
    zstyle ':chpwd:*' recent-dirs-file "$HOME/.cache/chpwd-recent-dirs"
fi

# osごとの設定
case ${OSTYPE} in
    darwin*)  # mac
        source ~/shell/platform/mac.sh
        ;;
    linux*)
        case ${WSL_DISTRO_NAME} in
            Ubuntu)  # windows(wsl)
                source ~/shell/platform/wsl.sh
                ;;
            *)  # linux
                source ~/shell/platform/linux.sh
                ;;
        esac
        ;;
    *)
        echo "ostype is not known"
        exit 1
        ;;
esac

source ~/shell/zsh/prompt.zsh
source ~/shell/alias.sh
source ~/shell/zsh/plugin.zsh

if is_command_exists "navi"; then
    eval "$(navi widget zsh)"
    # tmux の prefix (C-g) と競合するため Ctrl+N に変更
    bindkey '^g' send-break
    bindkey '^n' _navi_widget
fi

if [[ -e ~/shell/custom.sh ]]; then
    source ~/shell/custom.sh
fi

# ディレクトリ移動時の処理（履歴は chpwd_recent_dirs。Claude Code では ll がコンテキストを食う）
if [[ -z ${CLAUDECODE:-} ]]; then
    chpwd() {
        ll
    }
fi

# シェル起動時にGPUジョブのJobID・状態・待機理由・GPU枚数を表示
if command -v squeue >/dev/null 2>&1; then
  squeue --me -p gpu \
    -O 'JobID:10,Name:26,StateCompact:4,Reason:12,TimeUsed:13,NumNodes:6,tres-alloc:100' |
    sed -E '1s/TRES_ALLOC/GPUS/; s@[^ ]*gres/gpu=([0-9]+)[^ ]*@\1@; s/[[:blank:]]+$//' || true
fi

# TUI や SSH の異常終了後に残る端末状態（マウス・フォーカス・キーボード・カーソル非表示）を解除
autoload -Uz add-zsh-hook
_reset_terminal() {
    [[ -t 1 && ${TERM:-dumb} != dumb ]] || return 0
    printf '\e[?1000l\e[?1002l\e[?1003l\e[?1004l\e[?1005l\e[?1006l\e[=0u\e[?25h'
}
add-zsh-hook precmd _reset_terminal
