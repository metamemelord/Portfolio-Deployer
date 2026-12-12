# NGINX service routing

Set `PORTFOLIO_DOMAIN` to the bare domain, such as `example.com`. At that domain, the built-in routes work as follows:

| Hostname | Backend |
| --- | --- |
| `mcp.example.com` | `MCP_URL` |
| `api.example.com` with an exact `server_name` for a registered API | `API_URL` |
| `example.com` (the DNS apex, written `@` in a zone file) | `PORTFOLIO_URL` |
| Any other hostname matching `*.example.com` | `PORTFOLIO_URL` |

NGINX checks exact names before wildcard names, regardless of the order of their server blocks. When multiple leading wildcards match, the longest wins. For example, `*.team.example.com` takes priority over `*.example.com`. Reserve the apex and `mcp.<domain>` for their built-in routes and give each new service a unique exact hostname. [NGINX server name matching](https://nginx.org/en/docs/http/server_names.html)

NGINX's `*.example.com` also matches nested names such as `app.team.example.com`. A TLS certificate wildcard covers only one level. The certificate configured by `NGINX_SSL_CERT_PATH` must cover every hostname clients use, including a separate name for the apex if you use a wildcard certificate. `NGINX_SSL_KEY_PATH` points to the matching private-key PEM. [NGINX HTTPS configuration](https://nginx.org/en/docs/http/configuring_https_servers.html)

## Add a service

1. Create `services.d/<service>.conf.template` beside `render-nginx-conf.sh`. For an API at `api.<domain>`, use `services.d/api.conf.template`:

   ```nginx
   server {
       listen ${NGINX_PORT} ssl;
       listen [::]:${NGINX_PORT} ssl;
       listen ${NGINX_PORT} quic;
       listen [::]:${NGINX_PORT} quic;

       http2 on;
       http3 on;
       server_name api.${PORTFOLIO_DOMAIN};

       add_header Alt-Svc 'h3=":${NGINX_PORT}"; ma=86400' always;
       add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

       location / {
           proxy_pass "${API_URL}";
       }
   }
   ```

2. Point the service hostname at the proxy in DNS, either with an explicit record or through an existing wildcard record. Export `API_URL` as a plain HTTP URL reachable from NGINX, such as `http://127.0.0.1:8082`.
3. Render the configuration and validate it on the NGINX host before installing it and reloading the proxy:

   ```sh
   export API_URL=http://127.0.0.1:8082
   sh render-nginx-conf.sh > nginx.conf.candidate &&
       nginx -t -c "$(pwd)/nginx.conf.candidate"
   ```

The renderer reads all `services.d/*.conf.template` files and adds their server blocks inside `http`. Each `${UPPERCASE_VARIABLE}` used in a service template must be set and nonempty. The main renderer also requires `PORTFOLIO_DOMAIN`, `PORTFOLIO_NAME`, `PORTFOLIO_URL`, `MCP_NAME`, `MCP_URL`, `NGINX_SSL_CERT_PATH`, `NGINX_SSL_KEY_PATH`, `NGINX_HTTP_PORT`, and `NGINX_PORT`.

Added services inherit the shared TLS settings, HTTP/1.1 proxy settings, and forwarded headers. The existing port `NGINX_HTTP_PORT` redirect covers the apex and its subdomains. Keep `default_server` and QUIC `reuseport` on the listeners in the main template.
