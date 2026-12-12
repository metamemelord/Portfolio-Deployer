# NGINX service routing

Set `PORTFOLIO_DOMAIN` to the bare domain, such as `example.com`. When enabled, the built-in services use the following routes:

| Hostname | Backend |
| --- | --- |
| `mcp.example.com` with MCP enabled | `MCP_URL` |
| `api.example.com` with an exact `server_name` for a registered API | `API_URL` |
| `example.com` (the DNS apex, written `@` in a zone file) with Portfolio enabled | `PORTFOLIO_URL` |
| Any other hostname matching `*.example.com` with Portfolio enabled | `PORTFOLIO_URL` |
| `localhost` or `127.0.0.1` | `PORTFOLIO_URL` if Portfolio is enabled, otherwise `MCP_URL` if MCP is enabled |

Export `PORTFOLIO_NAME` and `PORTFOLIO_URL` to enable Portfolio. Export `MCP_NAME` and `MCP_URL` to enable MCP. The name variables are labels for the generated config. Leave a service's name variable unset to omit its block and skip its URL requirement. When only Portfolio is enabled, `mcp.example.com` is covered by the Portfolio wildcard unless an added service claims that exact hostname.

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

The renderer reads all `services.d/*.conf.template` files and adds their server blocks inside `http`. Each `${UPPERCASE_VARIABLE}` used in an included template must be set and nonempty. The shared requirements are `PORTFOLIO_DOMAIN`, `NGINX_SSL_CERT_PATH`, and `NGINX_SSL_KEY_PATH`. `NGINX_HTTP_PORT` defaults to `80` for redirects and `NGINX_PORT` defaults to `443` for HTTPS and HTTP/3.

Added services inherit the shared TLS settings, HTTP/1.1 proxy settings, and forwarded headers. The `NGINX_HTTP_PORT` redirect covers the apex, its subdomains, `localhost`, and `127.0.0.1`. For HTTPS certificate validation on loopback, the PEM certificate needs a DNS SAN for `localhost` and an IP SAN for `127.0.0.1`. Keep `default_server` and QUIC `reuseport` on the listeners in the main template.
