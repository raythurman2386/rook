# rook shell integration (bash)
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
    # Assign PS1 from command output so bash sees the \[...\] non-printing
    # markers in the prompt string itself; output of $(...) in PS1 is not
    # re-scanned for them and would render literally.
    PS1="$(rook prompt)"
    __rook_start_us=
    __rook_preexec_done=
    __rook_in_prompt=
    return $st
}

if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a"* ]]; then
    __rook_has_pc=0
    for __rook_pc_item in "${PROMPT_COMMAND[@]}"; do
        if [[ "$__rook_pc_item" == "__rook_precmd" ]]; then
            __rook_has_pc=1
            break
        fi
    done
    if [[ "$__rook_has_pc" == "0" ]]; then
        PROMPT_COMMAND=(__rook_precmd "${PROMPT_COMMAND[@]}")
    fi
    unset __rook_has_pc __rook_pc_item
else
    case ";${PROMPT_COMMAND:-};" in
        *";__rook_precmd;"*) ;;
        *)
            __rook_pc="${PROMPT_COMMAND#;}"
            PROMPT_COMMAND="__rook_precmd${__rook_pc:+;$__rook_pc}"
            unset __rook_pc
            ;;
    esac
fi
trap '__rook_preexec' DEBUG
PS2="$(ROOK_SHELL=bash rook prompt --continuation)"
