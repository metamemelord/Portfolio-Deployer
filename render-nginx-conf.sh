#!/bin/sh
set -eu

: "${PORTFOLIO_DOMAIN:?Set PORTFOLIO_DOMAIN}" \
  "${NGINX_SSL_CERT_PATH:?Set NGINX_SSL_CERT_PATH}" \
  "${NGINX_SSL_KEY_PATH:?Set NGINX_SSL_KEY_PATH}"

export NGINX_HTTP_PORT="${NGINX_HTTP_PORT:-80}"
export NGINX_PORT="${NGINX_PORT:-443}"

case "$PORTFOLIO_DOMAIN" in
    .*|*.|*..*|*[!a-zA-Z0-9.-]*)
        printf '%s\n' 'Set PORTFOLIO_DOMAIN to a bare domain such as example.com.' >&2
        exit 1
        ;;
esac

export NGINX_HTTPS_REDIRECT_AUTHORITY='$host:'"$NGINX_PORT"
if [ "$NGINX_PORT" = 443 ]; then
    NGINX_HTTPS_REDIRECT_AUTHORITY='$host'
fi

# Optional server blocks belong in services.d/*.conf.template beside this script.
template_dir=$(dirname "$0")
set -- "$template_dir"/services.d/*.conf.template
if [ ! -e "$1" ]; then
    set --
fi
if [ "${PORTFOLIO_NAME+x}" = x ]; then
    set -- "$template_dir/templates/portfolio.conf.template" "$@"
fi
if [ "${MCP_NAME+x}" = x ]; then
    export NGINX_MCP_SERVER_NAMES="mcp.$PORTFOLIO_DOMAIN"
    if [ "${PORTFOLIO_NAME+x}" != x ]; then
        NGINX_MCP_SERVER_NAMES="$NGINX_MCP_SERVER_NAMES localhost 127.0.0.1"
    fi
    set -- "$template_dir/templates/mcp.conf.template" "$@"
fi

# Render all files before emitting the config and preserve NGINX request variables.
awk '
    {
        sub(/\r$/, "")
        if (FILENAME == main_template && $0 == "    ${NGINX_SERVER_BLOCKS}") {
            config = config server_blocks
            next
        }
        remaining = $0
        rendered = ""
        while (match(remaining, /\$\{[A-Z_][A-Z0-9_]*\}/)) {
            name = substr(remaining, RSTART + 2, RLENGTH - 3)
            if (!(name in ENVIRON) || ENVIRON[name] == "") {
                print FILENAME ": Set " name | "cat >&2"
                failed = 1
                exit 1
            }
            rendered = rendered substr(remaining, 1, RSTART - 1) ENVIRON[name]
            remaining = substr(remaining, RSTART + RLENGTH)
        }
        if (FILENAME == main_template) {
            config = config rendered remaining "\n"
        } else {
            server_blocks = server_blocks rendered remaining "\n"
        }
    }
    END {
        if (!failed) {
            printf "%s", config
        }
    }
' main_template="$template_dir/nginx.conf.template" "$@" "$template_dir/nginx.conf.template"
