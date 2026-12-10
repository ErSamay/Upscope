# 0004: Caddy with on-demand TLS serves status page custom domains

| | |
|---|---|
| **Status** | Accepted |
| **Date** | 2026-12-10 |
| **Spec** | 022 |

## Context

Customers can show their status page on their own subdomain, for example `status.acme.com`, over HTTPS.
The domains are added at runtime by users, so we cannot list them in a deploy file ahead of time.

| Option | Verdict |
|---|---|
| kamal-proxy (Rails 8 default) | Issues certificates only for hosts listed in the deploy config. Cannot serve runtime domains alone |
| **Caddy with on-demand TLS** in front of the app | **Chosen.** Gets a certificate the first time a verified domain is visited, after asking the app |
| Cloudflare for SaaS (custom hostnames) | Good, but one vendor and a paid add-on. Revisit at scale |

## Decision

Caddy runs in front of the app and terminates TLS for customer domains with `on_demand_tls`.
Before it asks Let's Encrypt for a certificate, Caddy calls `GET /internal/tls/allowed?domain=...&token=...`.
The app answers `200` only when the token equals `TLS_ASK_TOKEN` and a status page has **verified** that domain
(its CNAME points at `STATUS_CNAME_TARGET`). Every other answer is `404`, so nobody can make us request
certificates for random hosts and hit Let's Encrypt rate limits.

Our own host (`APP_HOST`) keeps its normal certificate. Customer domains reach only the public status page routes
(`/`, `/access` and logo files); every other path is `404` there.

The Caddy setup itself is a deploy task. `docs/deploy/custom-domains.md` holds the config.

## Consequences

- One more process in production (Caddy), and port 443 goes to Caddy instead of the app's proxy.
- The first visit to a newly verified domain waits a few seconds for the certificate.
- The ask endpoint must stay fast and must not be cached by Caddy for long, so a removed domain stops quickly.
- If we outgrow this, Cloudflare for SaaS can replace Caddy without changing the app: the verification flow stays.
