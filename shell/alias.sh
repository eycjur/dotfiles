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
alias clear="clear && printf '\e[3J'"
alias drmia='docker rmi $(docker images -q)'

alias dotfiles="cd ~/dotfiles"

# どこからでも ~/dotfiles を更新する。
# リモートが force push されていても、ローカルに未 push コミットがなければ追従する。
# 未コミットの tracked 変更は一時 stash して復元し、失敗時は更新前の状態に戻して止まる。
# install の成否は見ない。
dotup() {
    local repo="${HOME}/dotfiles"
    local orig_head old_up stashed=0

    orig_head="$(git -C "${repo}" rev-parse HEAD)" || return 1
    old_up="$(git -C "${repo}" rev-parse -q --verify '@{u}')" || {
        echo "upstream ブランチが設定されていないため中断しました" >&2
        return 1
    }
    git -C "${repo}" fetch || return 1

    if [ "${orig_head}" = "$(git -C "${repo}" rev-parse '@{u}')" ]; then
        echo "すでに最新です"
        return 0
    fi

    if ! git -C "${repo}" merge-base --is-ancestor "${orig_head}" '@{u}' &&
        ! git -C "${repo}" merge-base --is-ancestor "${orig_head}" "${old_up}"; then
        echo "ローカルに未 push コミットがあるため中断しました" >&2
        return 1
    fi

    if [ -n "$(git -C "${repo}" status --porcelain --untracked-files=no)" ]; then
        git -C "${repo}" stash push -m "dotup-autostash" || return 1
        stashed=1
    fi

    if ! git -C "${repo}" reset --merge '@{u}' ||
        { [ "${stashed}" -eq 1 ] && ! git -C "${repo}" stash pop --index; }; then
        git -C "${repo}" reset --hard "${orig_head}" >/dev/null 2>&1
        [ "${stashed}" -eq 1 ] && git -C "${repo}" stash pop --index >/dev/null 2>&1 || true
        echo "更新またはローカル変更の復元に失敗したため元に戻しました" >&2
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

# 対象がディレクトリなら一覧表示、ファイルなら内容表示を行う。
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
  if [[ ${1-} == skills* && ${2-} == add ]]; then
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
alias cmj='copilot-commit 日本語'
alias cme='copilot-commit 英語'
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

# 掃除系コマンド
alias dprune='(docker stop $(docker ps -q) || true) && docker system prune --volumes -af && docker volume prune -af'
alias dcprune='docker compose down --rmi all --volumes --remove-orphans'
alias gprune="git fetch && git branch --merged | grep -v 'main' | grep -v 'develop' | grep -v '\*' | xargs git branch -d && git gc"
alias hprune='herdr workspace list | jq -r ".result.workspaces[].workspace_id" | while read -r id; do herdr workspace close "$id"; done'
alias tprune='tmux kill-server'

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
    alias -g codexconfigsandbox='~/dotfiles/codex/config.sandbox.toml'
    alias -g gitinfoexclude='$(git rev-parse --show-toplevel 2>/dev/null)/.git/info/exclude'
    alias -g gitconfiglocal='$(git rev-parse --show-toplevel 2>/dev/null)/.git/config'
fi
