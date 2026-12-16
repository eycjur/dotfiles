export PATH="${HOME}/bin:${PATH}"
export PATH="${HOME}/.poetry/bin:${PATH}"
export PATH="${HOME}/.local/bin:${PATH}"
export PATH="${HOME}/.cargo/bin:${PATH}"
export PATH="${HOME}/.local/go/bin:${PATH}"
export PATH="${HOME}/go/bin:${PATH}"
export PATH="${HOME}/local/golang/bin:${PATH}"
export PATH="${HOME}/local/go/bin:${PATH}"
export PATH="${HOME}/.rd/bin:${PATH}"  # rancher desktop
export PATH="${HOME}/.lmstudio/bin:${PATH}"
export PATH="${HOME}/.opencode/bin:${PATH}"
export PATH="/opt/homebrew/opt/coreutils/libexec/gnubin:${PATH}"
export PATH="/home/agent/.local/bin:${PATH}"

if TTY=$(tty) && [ -c "$TTY" ]; then
    export TTY
else
    unset TTY
fi
export UV_MALWARE_CHECK=1

# Local auto detect
if locale -a 2>/dev/null | grep -q "ja_JP.UTF-8"; then
    export LANG=ja_JP.UTF-8
    export LC_CTYPE=ja_JP.UTF-8
elif locale -a 2>/dev/null | grep -q "ja_JP.utf8"; then
    export LANG=ja_JP.utf8
    export LC_CTYPE=ja_JP.utf8
elif locale -a 2>/dev/null | grep -q "en_US.UTF-8"; then
    export LANG=en_US.UTF-8
    export LC_CTYPE=en_US.UTF-8
elif locale -a 2>/dev/null | grep -q "en_US.utf8"; then
    export LANG=en_US.utf8
    export LC_CTYPE=en_US.utf8
elif locale -a 2>/dev/null | grep -q "C.utf8"; then
    export LANG=C.utf8
    export LC_CTYPE=C.utf8
else
    export LANG=C
    export LC_CTYPE=C
fi
export COMPOSE_MENU=0
export DISABLE_TELEMETRY=1
export DO_NOT_TRACK=1
export OP_BIOMETRIC_UNLOCK_ENABLED=true
export NAVI_PATH="${HOME}/dotfiles/cheats"
