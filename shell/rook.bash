# rook shell integration (bash)
# Bash >= 4.4 records the command start time in PS0, after the prompt and all
# PROMPT_COMMAND hooks have finished and after readline (Tab completion,
# history search, bind -x widgets) has accepted the line. This keeps idle
# prompt time and completion/history UI time out of cmd_duration, and avoids
# touching the DEBUG trap (which other shell tools may also use).
# Older Bash uses a layered DEBUG trap instead.
__rook_start_us=
__rook_use_epoch=
__rook_legacy=
__rook_preexec_done=
__rook_in_prompt=
__rook_prev_trap=

__rook_precmd() {
    local st=$?
    local now_us duration_ms=0 jobs_n
    if [ -n "$__rook_legacy" ]; then __rook_in_prompt=1; fi
    if [ -n "$__rook_use_epoch" ]; then
        now_us="${EPOCHREALTIME//[.,]/}"
        if [ -n "$__rook_start_us" ] && [ "$now_us" -gt "$__rook_start_us" ] 2>/dev/null; then
            duration_ms=$(( (now_us - __rook_start_us) / 1000 ))
        fi
    elif [ -n "$__rook_start_us" ]; then
        now_us="$(rook time 2>/dev/null || echo 0)"
        if [ "$now_us" -gt "$__rook_start_us" ] 2>/dev/null; then
            duration_ms=$(( now_us - __rook_start_us ))
        fi
    fi
    jobs_n=$(jobs -p 2>/dev/null | wc -l)
    export ROOK_STATUS=$st ROOK_DURATION=$duration_ms ROOK_JOBS=$jobs_n ROOK_SHELL=bash
    # Assign PS1 from command output so bash sees the \[...\] non-printing
    # markers in the prompt string itself; output of $(...) in PS1 is not
    # re-scanned for them and would render literally.
    PS1="$(rook prompt)"
    __rook_start_us=
    __rook_preexec_done=
    return $st
}

__rook_prompt_done() {
    __rook_in_prompt=
}

__rook_preexec_ps0() {
    rook time 2>/dev/null || echo 0
}

if [[ ${BASH_VERSINFO[0]:-0} -gt 4 || ( ${BASH_VERSINFO[0]:-0} -eq 4 && ${BASH_VERSINFO[1]:-0} -ge 4 ) ]]; then
    # Drop a legacy rook DEBUG trap left by an older init when visible; if this
    # file is being sourced, Bash restores the old trap after source returns,
    # so keep the stale action harmless with a no-op function as well.
    case "$(trap -p DEBUG)" in
        "trap -- '__rook_preexec' DEBUG") trap - DEBUG ;;
    esac
    __rook_preexec() { return 0; }
    if [ -n "${EPOCHREALTIME:-}" ]; then
        __rook_use_epoch=1
        if [[ "${PS0-}" != *"__rook_start_us"* ]]; then
            PS0='${__rook_start_us:$((__rook_start_us=${EPOCHREALTIME//[.,]/},0)):0}'"${PS0-}"
        fi
    else
        if [[ "${PS0-}" != *"__rook_preexec_ps0"* ]]; then
            PS0='${__rook_start_us:$((__rook_start_us="$(__rook_preexec_ps0)",0)):0}'"${PS0-}"
        fi
    fi
else
    __rook_legacy=1
    __rook_preexec() {
        # Ignore hooks inside PROMPT_COMMAND, programmable completion (Tab),
        # and readline bind -x widgets (e.g. Ctrl-R search).
        if [ -n "$__rook_in_prompt" ] || [ -n "$__rook_preexec_done" ] || [ -n "${COMP_LINE:-}" ] || [ -n "${READLINE_LINE+x}" ]; then return; fi
        case "${BASH_COMMAND:-}" in
            __rook_precmd|__rook_prompt_done|__rook_preexec) return ;;
        esac
        __rook_preexec_done=1
        __rook_start_us="$(rook time 2>/dev/null || echo 0)"
    }
    eval "__rook_dt=($(trap -p DEBUG))"
    __rook_prev_trap="${__rook_dt[2]-}"
    unset __rook_dt
    if [ -z "$__rook_prev_trap" ]; then
        trap '__rook_preexec' DEBUG
    elif [[ "$__rook_prev_trap" != *"__rook_preexec"* ]]; then
        __rook_preexec_all() {
            local __rook_prev_arg="$1"
            eval -- "$__rook_prev_trap"
            __rook_preexec
            : "$__rook_prev_arg"
        }
        trap '__rook_preexec_all "$_"' DEBUG
    fi
fi

if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a"* ]]; then
    __rook_has_pre=0
    __rook_has_done=0
    for __rook_pc_item in "${PROMPT_COMMAND[@]}"; do
        [[ "$__rook_pc_item" == "__rook_precmd" ]] && __rook_has_pre=1
        [[ "$__rook_pc_item" == "__rook_prompt_done" ]] && __rook_has_done=1
    done
    [[ "$__rook_has_pre" == "0" ]] && PROMPT_COMMAND=(__rook_precmd "${PROMPT_COMMAND[@]}")
    if [ -n "$__rook_legacy" ] && [[ "$__rook_has_done" == "0" ]]; then
        PROMPT_COMMAND+=("__rook_prompt_done")
    fi
    unset __rook_has_pre __rook_has_done __rook_pc_item
else
    case ";${PROMPT_COMMAND:-};" in
        *";__rook_precmd;"*) ;;
        *)
            __rook_pc="${PROMPT_COMMAND#;}"
            PROMPT_COMMAND="__rook_precmd${__rook_pc:+;$__rook_pc}"
            unset __rook_pc
            ;;
    esac
    if [ -n "$__rook_legacy" ]; then
        case ";${PROMPT_COMMAND:-};" in
            *";__rook_prompt_done;"*) ;;
            *)
                __rook_pc="${PROMPT_COMMAND%;}"
                PROMPT_COMMAND="${__rook_pc:+$__rook_pc;}__rook_prompt_done"
                unset __rook_pc
                ;;
        esac
    fi
fi
PS2="$(ROOK_SHELL=bash rook prompt --continuation)"
