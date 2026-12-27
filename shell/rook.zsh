# rook shell integration (zsh)
setopt prompt_subst
autoload -Uz add-zsh-hook
zmodload zsh/datetime 2>/dev/null
zmodload zsh/parameter 2>/dev/null
typeset -g __rook_start=0

__rook_preexec() {
    __rook_start=$EPOCHREALTIME
}

__rook_precmd() {
    local st=$?
    local now=$EPOCHREALTIME
    local dur=0
    if (( __rook_start > 0 )); then
        dur=$(( (now - __rook_start) * 1000 ))
    fi
    export ROOK_STATUS=$st ROOK_DURATION=${dur%.*} ROOK_JOBS=$#jobstates ROOK_SHELL=zsh
    __rook_start=0
}

add-zsh-hook precmd __rook_precmd
add-zsh-hook preexec __rook_preexec
PROMPT='$(rook prompt)'
RPROMPT='$(rook prompt --right)'
