# rook shell integration (fish)
set -g __rook_start_ms 0

function __rook_preexec --on-event fish_preexec
    set -g __rook_start_ms (command date +%s%3N 2>/dev/null; or echo 0)
end

function fish_prompt
    set -l st $status
    set -l dur 0
    if test $__rook_start_ms -gt 0 2>/dev/null
        set -l now_ms (command date +%s%3N 2>/dev/null; or echo 0)
        set dur (math $now_ms - $__rook_start_ms)
        if test $dur -lt 0
            set dur 0
        end
    end
    set -g __rook_start_ms 0
    ROOK_STATUS=$st ROOK_DURATION=$dur ROOK_JOBS=(count (jobs -p 2>/dev/null)) ROOK_SHELL=fish rook prompt
end

function fish_right_prompt
    ROOK_SHELL=fish rook prompt --right
end
