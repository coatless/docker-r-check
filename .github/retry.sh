# shellcheck shell=bash
# retry <command> runs a command until it works, five times at most. The
# registry answers "unknown blob" or "too many requests" now and then, and
# the same request works a little later.
retry() {
    local n=1
    until "$@"; do
        [ "$n" -lt 5 ] || { echo "gave up after $n tries: $*" >&2; return 1; }
        sleep $((n * 30))
        n=$((n + 1))
    done
}
