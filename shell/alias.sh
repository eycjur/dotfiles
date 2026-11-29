source ~/shell/functions.sh

# コマンドのオプションをデフォルトにする
alias ls='LC_COLLATE=C ls -AF --color'
alias ll='ls -lh --time-style=long-iso'
alias rm='rm -v'
alias cp='cp -v'
alias mv='mv -v'
alias mkdir='mkdir -p'
alias du="du -bha -d 1 . | sort -hr"
alias df="df -hT"

# 短縮コマンド
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."

alias a="agentsb"
alias c="cursor"
alias ca="cursor-agent"
alias cad="cursor-agent --yolo"
alias cc="claude"
alias ccc="claude -c"
alias ccdns="claude --dangerously-skip-permissions --settings '{\"sandbox\":{\"enabled\":false}}'"
alias ccd="claude --dangerously-skip-permissions"
alias cccd="claude -c --dangerously-skip-permissions"
alias cdc="codex resume --last"
alias cdd="codex --yolo"
alias cdcd="codex resume --last --yolo"
alias oc="opencode"
alias occ="opencode -c"
alias ocd="opencode --auto"
alias occd="opencode -c --auto"

alias ct="container"
alias d="docker"
alias e="exit"
alias g="git"
# alias h="history 1"
# alias h="hermes"
alias h="herdr"
alias l="limactl"
alias m="multipass"
alias s="sbx"
alias t="tmux"
alias y="yazi"
alias pc="pre-commit"
alias pca="pre-commit run --all-files"

set_alias_if_success "dc" "docker-compose"
set_alias_if_success "dc" "docker compose"
alias tf="terraform"
alias his="history 1 | grep "
alias psa="ps aucr"
# cd -q にすると zsh の chpwd_recent_dirs が履歴に残さない
mkcd() { mkdir -p "$@" && cd "$1"; }
groot() { cd "$(git rev-parse --show-toplevel)"; }
secret-shell() { op run --env-file="$PWD/.env" -- zsh; }
alias clear="clear && printf '\e[3J'"
alias drmia='docker rmi $(docker images -q)'

alias dotfiles="cd ~/dotfiles"

# どこからでも ~/dotfiles を更新する。fast-forward できないときは何も変えずに止まる。
# install の成否は見ない。
dotup() {
    local repo="${HOME}/dotfiles"
    if ! git -C "${repo}" pull --ff-only; then
        echo "pull できなかったので中断しました" >&2
        return 1
    fi
    sh "${repo}/install.sh" || true
    if [ -n "${ZSH_VERSION:-}" ]; then
        source "${HOME}/.zshenv"
        source "${HOME}/.zshrc"
    else
        source "${HOME}/.bashrc"
    fi
}
alias cdw="cd $WORKSPACE_DIR"

# コマンドを上書きする
set_alias_if_success "cat" "bat -pP"
set_alias_if_success "du" "dust"
set_alias_if_success "df" "duf"
set_alias_if_success "grep" "rg"
set_alias_if_success "ls" "gls -AF --color"
set_alias_if_success "ll" "gls -lhAF --time-style=long-iso --color"
set_alias_if_success "ls" 'eza -aF=always'
set_alias_if_success "ll" 'eza -alhH -F=always --group --git --time-style=long-iso --color-scale=all'
set_alias_if_success "vim" "nvim"
set_alias_if_success "vi" "vim"
set_alias_if_success "diff" "difft"

# ls / cat は上のエイリアスが、関数を読むときに展開される。
# eza があれば eza、なければ ls。bat があれば bat、なければ cat。
lc() {
  local target="."

  if [[ $# -gt 0 ]]; then
    if [[ "$1" != -* || -d "$1" || -f "$1" ]]; then
      target="$1"
      shift
    elif [[ $# -ge 2 ]]; then
      local last="${@:$#}"
      if [[ "$last" != -* && ( -d "$last" || -f "$last" ) ]]; then
        target="$last"
        set -- "${@:1:$(( $# - 1 ))}"
      fi
    fi
  fi

  if [[ -d "$target" ]]; then
    ls "$@" -- "$target"
  elif [[ -f "$target" ]]; then
    cat "$@" -- "$target"
  else
    echo "Not found: $target" >&2
    return 1
  fi
}

# npx skills add に既定オプションを付与する（回避したいときは `\npx ...` または `command npx ...`）
__npx() {
  if [[ ${1-} == skills && ${2-} == add ]]; then
    command npx "$@" -g -a codex -a cursor -a claude-code -y
  else
    command npx "$@"
  fi
}
alias npx='__npx'

# gitコマンドをgit不要にする
alias add="git add"
alias br="git br"
alias ch="git ch"
alias cm="git cm"
alias cmj='copilot -p "次の差分をもとにコミットを行うコマンドを生成し実行してください。\n\n $(git diff --staged)" --allow-all-tools'
alias cme='copilot -p "次の差分をもとにコミットを行うコマンドを生成し実行してください。ただし、コミットメッセージは英語で生成してください。\n\n $(git diff --staged)" --allow-all-tools'
alias cma="git cma"
alias dff="git dff"
alias dfc="git dfc"
alias down="git down"
alias pu="git pu"
alias push="git push"
alias pushf="git pushf"
alias pull="git pull"
alias rb="git rb"
alias rbi="git rbi"
alias rs="git rs"
alias sl="git sl"
alias ss="git ss"
alias sp="git sp"
alias sp-abort="git sp-abort"
alias st="git st"
alias st-detail="GIT_TRACE=1 GIT_TRACE_PERFORMANCE=1 git st"
alias sw="git sw"
alias log="git graph"
alias gopen='open $(git config --get remote.origin.url)'

# パッケージ更新（formula / cask / mise / Claude Code / Codex / uv）
# brew upgrade は --cask を付けない。--greedy で :latest と auto_updates の cask も含める。
# 確認プロンプトが既定なので -y を付ける。
upgrade() {
  is_command_exists brew && { brew update && brew upgrade --greedy -y || return; }
  is_command_exists mise && { mise upgrade --global --bump || return; }
  is_command_exists claude && { claude update || return; }
  is_command_exists codex && { codex update || return; }
  is_command_exists uv && { uv tool upgrade --all && uv python upgrade || return; }
}

# 掃除系コマンド
alias dprune='(docker stop $(docker ps -q) || true) && docker system prune --volumes -af && docker volume prune -af'
alias dcprune='docker compose down --rmi all --volumes --remove-orphans'
alias gprune="git fetch && git branch --merged | grep -v 'main' | grep -v 'develop' | grep -v '\*' | xargs git branch -d && git gc"
alias hprune='herdr workspace list | jq -r ".result.workspaces[].workspace_id" | while read -r id; do herdr workspace close "$id"; done'
alias tprune='tmux kill-server'
vprune() {
    unset HISTFILE
    # zsh でも bash と同じく、一致しない glob はそのまま rm に渡す（rm -f が無視する）。
    # rm dir/* の確認（sure you want to delete all ...）も出さない。
    [ -n "$ZSH_VERSION" ] && setopt local_options no_nomatch rm_star_silent

    # Docker（デーモン起動中のみ）
    if command -v docker >/dev/null && docker info >/dev/null 2>&1; then
        docker builder prune -f
        docker scout cache prune --sboms -f
    fi

    # パッケージキャッシュ
    command -v brew    >/dev/null && brew cleanup -s --prune=all
    command -v uv      >/dev/null && uv cache clean
    command -v pip     >/dev/null && pip cache purge
    command -v pnpm    >/dev/null && pnpm store prune
    command -v yarn    >/dev/null && yarn cache clean
    command -v go      >/dev/null && go clean -cache -testcache -modcache
    command -v mise    >/dev/null && mise prune -y
    command -v limactl >/dev/null && limactl prune
    command -v trivy   >/dev/null && trivy clean --all

    # npm（cache clean では _npx が残る）
    if command -v npm >/dev/null; then
        npm cache clean --force || {
            sudo chown -R "$(id -u):$(id -g)" "$HOME/.npm" &&
            npm cache clean --force
        }
    fi
    rm -rfv -- ~/.npm/_npx

    # ユーザーのキャッシュ・ログ（各アプリが再生成する）
    rm -rfv -- ~/Library/Caches/* ~/Library/Logs/*

    # Python
    rm -rfv -- "$HOME/Library/Application Support/virtualenv"

    # Jupyter の実行時ファイル（停止済みサーバーの接続情報・トークン）
    rm -rfv -- ~/Library/Jupyter/runtime/*

    # Google / Edge の自動更新履歴
    rm -fv -- "$HOME/Library/Application Support"/{Google/GoogleUpdater,Microsoft/EdgeUpdater}/updater_history.jsonl*

    # Xcode
    if command -v xcrun >/dev/null; then
        rm -rfv -- ~/Library/Developer/Xcode/DerivedData
        xcrun simctl delete unavailable
    fi

    # VS Code・Cursor
    local app
    for app in Code Cursor; do
        local base="$HOME/Library/Application Support/$app"
        rm -rfv -- "$base/User/History" \
            "$base/logs" \
            "$base/Crashpad/completed" \
            "$base"/{Cache,CachedData,CachedExtensions,CachedExtensionVSIXs,CachedProfilesData,GPUCache,"Code Cache","Service Worker/CacheStorage"} \
            "$base"/User/workspaceStorage/*/ms-vscode.js-debug/.profile
    done

    # Google Driveログ
    rm -rfv -- "$HOME/Library/Application Support/Google/DriveFS/Logs"

    # Wrangler のデバッグログ（API キー入りのリクエスト URL が残る）
    rm -rfv -- ~/Library/Preferences/.wrangler/logs

    # シェル・Python
    rm -fv -- ~/.zsh_history ~/.python_history

    # AIエージェント
    rm -rfv -- ~/.claude/history.jsonl \
        ~/.claude/paste-cache \
        ~/.codex/history.jsonl \
        ~/.codex/logs_*.sqlite*
}

# どこで実行しても $HOME を gitleaks で走査し、結果を ./gitleaks.log に出す。
# 上限サイズ超過・権限不足で読み飛ばした旨の警告は表示しない。
# 事前に vprune で不要なファイルを削除しておくことを推奨。
vscan() {
    gitleaks dir "$HOME" --redact=100 --no-color -v --max-target-megabytes 50 "$@" -c /dev/stdin <<'EOF' 2>&1 | command grep --line-buffered -v -E 'skipping file: too large|permission denied' | tee gitleaks.log
[extend]
useDefault = true

# 1) 自分の秘密が入らない場所
[[allowlists]]
paths = [
    # キャッシュ
    '(?i)(^|[/.])(caches?|_cacache|__pycache__|CacheStorage|Code Cache|ScriptCache|Local Storage/leveldb)/',
    # 外部から入れたコード・テスト用データ
    '(?i)(^|/)(extensions|node_modules|site-packages|[.](venv|tox|next)|[.]nvm/versions|mise/installs|go/pkg/mod|pnpm/store|antigen/bundles|plugins/marketplaces|[.]tmp/plugins|tests?|testdata|fixtures)/',
    # アプリ本体・ビルド生成物
    '(?i)([.]app/Contents|[.]appbundle|_CodeSignature|DerivedData|Build/Intermediates[.]noindex)/',
    # VM・シミュレータ
    'Library/(Application Support/(com[.]docker[.]sandboxes|Claude/vm_bundles|cloud-code/api-metadata)|Developer/Core(Device|Simulator))/',
    # 自分の出力・バイナリ
    '(^|/)gitleaks[.]log$',
    '[.](asar|pak|erofs|img|raw|qcow2|vmdk|dmg|iso|onnx|tflite|mil|sst|ldb|pptx|docx|xlsx|pdf|zip|jar|dylib|vscdb(-wal|-shm)?|sqlite3-wal)$'
]

# 2) ログ中の generic-api-key（UUID・一時トークンが大半）。固有形式のルールは検出を続ける
[[allowlists]]
targetRules = ["generic-api-key"]
paths = ['(^|/)Logs?/', '[.](log|ips|zenc)$']

# 3) 値の形による generic-api-key の誤検知（beta フラグ名、keybindings のキー操作）
[[allowlists]]
targetRules = ["generic-api-key"]
regexes = [
    '^[a-z]+(-[a-z0-9]+)*-20\d{2}-\d{2}-\d{2}$',
    '^[a-z]+(\+[a-z0-9\[\]\-]+)+$'
]
EOF
}


if [ -n "${ZSH_VERSION:-}" ]; then
    # globalのalias (zsh only)
    alias -g G='grep'
    alias -g L='less'

    # 設定ファイルの短縮アクセス
    alias -g sshconfig='~/.ssh/config'
    alias -g zshenv='~/dotfiles/.zshenv'
    alias -g zshrc='~/dotfiles/.zshrc'
    alias -g bashrc='~/dotfiles/.bashrc'
    alias -g vimrc='~/dotfiles/.vimrc'
    alias -g herdrconfig='~/dotfiles/.config/herdr/config.toml'
    alias -g agentsbconfig='~/dotfiles/.config/agentsb/config.toml'
    alias -g gitconfig='~/dotfiles/.gitconfig'
    alias -g gitconfiglocal='~/dotfiles/.gitconfig.local'
    alias -g gitignore='~/dotfiles/.config/git/ignore'
    alias -g aliassh='~/dotfiles/shell/alias.sh'
    alias -g envsh='~/dotfiles/shell/env.sh'
    alias -g fzfsh='~/dotfiles/shell/fzf.sh'
    alias -g functionsh='~/dotfiles/shell/functions.sh'
    alias -g promptzsh='~/dotfiles/shell/zsh/prompt.zsh'
    alias -g customsh='~/dotfiles/shell/custom.sh'
    alias -g claudemd='~/dotfiles/claude/CLAUDE.md'
    alias -g agentsmd='~/dotfiles/codex/AGENTS.md'
    alias -g claudesettings='~/dotfiles/claude/settings.json'
    alias -g claudesettingssandbox='~/dotfiles/claude/settings.sandbox.json'
    alias -g codexconfig='~/dotfiles/codex/config.toml'
    alias -g gitinfoexclude='$(git rev-parse --show-toplevel 2>/dev/null)/.git/info/exclude'
    alias -g gitconfiglocal='$(git rev-parse --show-toplevel 2>/dev/null)/.git/config'
fi
