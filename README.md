# Portfolio Deployer

NGINX serves the portfolio, MCP, and other subdomains over HTTPS with HTTP/2 and HTTP/3. It terminates TLS and forwards requests to plain HTTP backends.

Set the required domain, backend, listener, and PEM path variables, then render and validate the configuration:

```sh
sh render-nginx-conf.sh > nginx.conf.candidate &&
    nginx -t -c "$(pwd)/nginx.conf.candidate"
```

See [AGENTS.md](AGENTS.md) for the required variables, hostname routing rules, and an example of adding a subdomain service.
