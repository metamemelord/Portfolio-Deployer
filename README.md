# Portfolio Deployer

NGINX serves the portfolio, MCP, and other subdomains over HTTPS with HTTP/2 and HTTP/3. It terminates TLS and forwards requests to plain HTTP backends.

Set `PORTFOLIO_DOMAIN`, `NGINX_SSL_CERT_PATH`, and `NGINX_SSL_KEY_PATH`. To enable Portfolio, also set `PORTFOLIO_NAME` and `PORTFOLIO_URL`. To enable MCP, set `MCP_NAME` and `MCP_URL`. Leave a service's name unset to omit its configuration.

`localhost` and `127.0.0.1` route to Portfolio when enabled, or to MCP when MCP is the only enabled built-in. For HTTPS on these addresses, use a trusted certificate that covers them.

`NGINX_HTTP_PORT` defaults to `80` for HTTP redirects, and `NGINX_PORT` defaults to `443` for HTTPS. Render and validate the configuration:

```sh
sh render-nginx-conf.sh > nginx.conf.candidate &&
    nginx -t -c "$(pwd)/nginx.conf.candidate"
```

See [AGENTS.md](AGENTS.md) for the required variables, hostname routing rules, and an example of adding a subdomain service.
