# 上流の変更が勝手に入らないよう、antigen はコミット、bundle はタグで固定する（更新時はここを書き換える）
ANTIGEN_COMMIT="235311dbd282bd18dce1e965b3e9ffb13af04da2"  # v2.3.0
if [ ! -e ~/.zsh/antigen/antigen.zsh ]; then
    mkdir -p ~/.zsh/antigen
    git -C ~/.zsh/antigen init -q
    git -C ~/.zsh/antigen remote add origin https://github.com/zsh-users/antigen.git
    git -C ~/.zsh/antigen fetch --depth 1 origin "${ANTIGEN_COMMIT}"
    git -C ~/.zsh/antigen checkout -q FETCH_HEAD
fi
source ~/.zsh/antigen/antigen.zsh

antigen bundle zsh-users/zsh-completions --branch=0.36.0
antigen bundle zsh-users/zsh-autosuggestions --branch=v0.7.1
antigen bundle zsh-users/zsh-syntax-highlighting --branch=0.8.0
antigen apply

# settings for syntax-highlighting
# https://github.com/zsh-users/zsh-syntax-highlighting/blob/master/highlighters/main/main-highlighter.zsh
ZSH_HIGHLIGHT_HIGHLIGHTERS+=(brackets cursor)
typeset -A ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[alias]='fg=green,bold'
ZSH_HIGHLIGHT_STYLES[path]='fg=cyan'
ZSH_HIGHLIGHT_STYLES[cursor-matchingbracket]='standout'
