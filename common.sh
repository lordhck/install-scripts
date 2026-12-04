# shellcheck shell=bash

if [[ -t 1 ]]; then
    RED=$'\e[31m' GREEN=$'\e[32m'
    BOLD=$'\e[1m' DIM=$'\e[2m' RESET=$'\e[0m' CR=$'\r'
else
    RED='' GREEN='' BOLD='' DIM='' RESET='' CR=''
fi

STEP=''
LOG=''

# set -e ends silently on a failure that has no die of its own. Only
# the main shell reports it: a failed $(...) is reported by its caller.
trap '[[ $BASHPID == "$$" ]] && die "unexpected error at line $LINENO: $BASH_COMMAND"' ERR

# Does nothing until a tool sets LOG.
log() {
    [[ -n "$LOG" ]] && printf '%(%F %T)T %s\n' -1 "$*" >> "$LOG"
    return 0
}

msg() {
    printf '\n%s==> %s%s\n' "$BOLD" "$*" "$RESET"
    log "==> $*"
}

status() {
    STEP="$*"
    [[ -n "$CR" ]] && printf '[    ] %s' "$STEP"
    return 0
}

progress() {
    [[ -n "$CR" ]] && printf '%s[    ] %s (%s/%s)' "$CR" "$STEP" "$1" "$2"
    return 0
}

ok() {
    printf '%s[%s OK %s] %s' "$CR" "$GREEN" "$RESET" "$STEP"
    [[ -n "${1:-}" ]] && printf ' %s(%s)%s' "$DIM" "$1" "$RESET"
    printf '\n'
    log "OK   $STEP${1:+ ($1)}"
    STEP=''
}

die() {
    local title="${STEP:-${1:-}}" line

    # A failing log write must not loop back here through the ERR trap.
    trap - ERR
    [[ -n "$STEP" ]] || shift
    printf '%s[%sFAIL%s] %s\n' "$CR" "$RED" "$RESET" "$title" >&2
    log "FAIL $title"

    # A pipe, not <(...): that needs /dev/fd, which a bare chroot lacks.
    printf '%s\n' "$@" | while IFS= read -r line; do
        [[ -n "$line" ]] || continue
        printf '\t%s-> %s%s\n' "$DIM" "$line" "$RESET" >&2
        log "       -> $line"
    done

    exit 1
}

mkd() {
    local dir="$1" mode="${2:-755}"

    mkdir -p "$dir" || die "failed to create '$dir'"
    chmod "$mode" "$dir" || die "failed to chmod '$dir'"
}

lns() {
    local target="$1" link="$2"

    [[ -e "$link" && ! -L "$link" ]] && die "refusing to replace '$link'"
    ln -sfn "$target" "$link" || die "failed to link '$link'"
}
