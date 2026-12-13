# Portfolio Deployer

NGINX serves the portfolio, MCP, and other subdomains over HTTPS with HTTP/2 and HTTP/3. It terminates TLS and forwards requests to plain HTTP backends.

Set `PORTFOLIO_NAME`, `PORTFOLIO_DOMAIN`, `PORTFOLIO_URL`, `NGINX_SSL_CERT_PATH`, and `NGINX_SSL_KEY_PATH`. To enable MCP, set `MCP_NAME` and `MCP_URL`. Leave `MCP_NAME` empty to omit its configuration.

`localhost` and `127.0.0.1` route to Portfolio. For HTTPS on these addresses, use a trusted certificate that covers them.

`NGINX_HTTP_PORT` defaults to `80`, and `NGINX_PORT` defaults to `443` for HTTPS. The HTTP `/health` route on `PORTFOLIO_DOMAIN` proxies to `PORTFOLIO_URL`. Other HTTP requests for known hosts redirect to HTTPS. Render and validate the configuration:

```sh
sh render-nginx-conf.sh > nginx.conf.candidate &&
    nginx -t -c "$(pwd)/nginx.conf.candidate"
```

See [AGENTS.md](AGENTS.md) for the required variables, hostname routing rules, and an example of adding a subdomain service.
