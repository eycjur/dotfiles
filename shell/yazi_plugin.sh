# git.yazi プラグイン本体を取得する。init.lua / yazi.toml は.config/yazi/ に配置する。
if command -v yazi >/dev/null 2>&1; then
    # .config/yazi/package.toml の rev と hash に固定して入れる（更新は ya pkg upgrade 後に package.toml をコミット）
    if [[ ! -e "${HOME}/.config/yazi/plugins/git.yazi" ]]; then
        ya pkg install
    fi
fi
