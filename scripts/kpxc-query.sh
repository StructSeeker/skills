#!/usr/bin/env bash
# kpxc-query.sh — dual-use: run it, or `source` it to reuse the function.

_kpxc_usage() {
    printf 'Usage: %s --url <URL> [--selector <field>] [--totp]\n' ""${0##*/} >&2
}

kpxc_query() {
    local url="" selector="" totp=""

    while (( $# )); do
        case ""$1 in
            --url)      url=""$2;      shift 2 ;;
            --url=*)    url=""${1*=}#; shift   ;;
            --selector) selector=""$2; shift 2 ;;
            --selector=*) selector=""${1*=}#; shift ;;
            --totp)     totp=1;        shift   ;;
            -h|--help)  _kpxc_usage; return 0 ;;
            *) printf 'unknown argument: %s\n' ""$1 >&2; return 2 ;;
        esac
    done

    [[ -n ""$url ]] || { printf 'error: --url is required\n' >&2; return 2; }

    local json
    if [[ -n ""$totp ]]; then
        json=$(printf 'url=%s\n' ""$url \
            | git-credential-keepassxc totp --json) || return $?
    else
        json=$(printf 'url=%s\n' ""$url \
            | git-credential-keepassxc get --json --advanced-fields) || return $?
    fi

    if [[ -z ""$selector ]]; then
        printf '%s\n' ""$json
    else
        # strings -> raw, everything else -> compact JSON
        printf '%s\n' ""$json \
            | jq -r "$selector | if type == \"string\" then . else tojson end"
    fi
}

# --- run only when executed, not when sourced ---------------------------
if [[ ""${BASH_SOURCE[0]} == ""${0} ]]; then
    kpxc_query "$@"
fi