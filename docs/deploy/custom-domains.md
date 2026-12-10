# Custom domains for status pages (spec 022)

How a customer's `status.acme.com` reaches their Upscope status page over HTTPS. The decision is in
`docs/decisions/0004-caddy-on-demand-tls-for-custom-domains.md`.

## How it fits together

1. The customer sets **Custom domain** on the status page settings tab, for example `status.acme.com`.
2. They add a DNS record: `CNAME status.acme.com` to the value of `STATUS_CNAME_TARGET` (for example `domains.upscope.example`).
3. `StatusPages::VerifyPendingDomainsJob` checks DNS every 10 minutes for 72 hours ("Check now" checks at once).
   A CNAME to the target, or A and AAAA records equal to the target's (flattening DNS providers), verifies the domain.
4. The first HTTPS visit makes Caddy ask the app `GET /internal/tls/allowed?domain=status.acme.com&token=...`.
   The app answers `200` for verified domains only. Caddy then gets a certificate from Let's Encrypt.
5. Caddy forwards the request to the app with the original `Host`. The app serves the page by host.
6. Verified domains are re-checked daily. Three failed checks in a row move a domain back to pending.

## App settings (ENV)

| Key | Example | Notes |
|---|---|---|
| `STATUS_CNAME_TARGET` | `domains.upscope.example` | A DNS name that points at the Caddy server (A and AAAA records) |
| `TLS_ASK_TOKEN` | a long random string | Shared with Caddy. Generate with `openssl rand -hex 32` |
| `APP_HOST` | `app.upscope.example` | Our own host. Customer domains may not be under its registrable domain |

## DNS for our side

- `app.upscope.example`: A and AAAA records to the server.
- `domains.upscope.example` (the CNAME target): A and AAAA records to the same server.

## Caddyfile

```caddyfile
{
	email ops@upscope.example
	on_demand_tls {
		ask http://app:3000/internal/tls/allowed?token={$TLS_ASK_TOKEN}
	}
}

# Our own host, with a normal certificate.
app.upscope.example {
	reverse_proxy app:3000
}

# Every other host: customer status page domains. Certificates only after the app says yes.
https:// {
	tls {
		on_demand
	}
	reverse_proxy app:3000
}
```

Caddy adds `domain=<host>` to the ask URL itself. `app:3000` is the app container on the private network; the ask
endpoint must not be reachable from the internet without the token (it returns 404 without it anyway).

## Checks after deploy

1. `curl -i "http://app:3000/internal/tls/allowed?domain=status.acme.com&token=$TLS_ASK_TOKEN"` from the Caddy host:
   `200` for a verified domain, `404` otherwise.
2. Open `https://status.acme.com`: the page loads with a valid certificate.
3. Open `https://status.acme.com/login`: `404`.

## Files (logos)

Logos are stored with Active Storage and served through the app (proxy mode), so they load on customer domains too.
Production uses `ACTIVE_STORAGE_SERVICE=local` with a persistent volume for `storage/` until S3 is chosen.
Choosing S3 means adding the `aws-sdk-s3` gem to the production group and setting `ACTIVE_STORAGE_SERVICE=s3`
and the `STORAGE_*` keys.
