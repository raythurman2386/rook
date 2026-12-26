# rook shell integration (bash)
if [ -z "${__ROOK_BASH_HOOKED:-}" ]; then
    __ROOK_BASH_HOOKED=1
    __rook_start_us=
    __rook_preexec_done=
    __rook_in_prompt=

    __rook_preexec() {
        if [ -n "$__rook_in_prompt" ] || [ -n "$__rook_preexec_done" ]; then return; fi
        __rook_preexec_done=1
        __rook_start_us="${EPOCHREALTIME//./}"
    }

    __rook_precmd() {
        local st=$?
        __rook_in_prompt=1
        local now_us duration_ms=0 jobs_n
        now_us="${EPOCHREALTIME//./}"
        if [ -n "$__rook_start_us" ] && [ "$now_us" -gt "$__rook_start_us" ] 2>/dev/null; then
            duration_ms=$(( (now_us - __rook_start_us) / 1000 ))
        fi
        jobs_n=$(jobs -p 2>/dev/null | wc -l)
        export ROOK_STATUS=$st ROOK_DURATION=$duration_ms ROOK_JOBS=$jobs_n ROOK_SHELL=bash
        __rook_start_us=
        __rook_preexec_done=
        __rook_in_prompt=
    }

    PROMPT_COMMAND="__rook_precmd${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
    trap '__rook_preexec' DEBUG
    PS1='$(rook prompt)'
    PS2='$(rook prompt --continuation)'
fi
