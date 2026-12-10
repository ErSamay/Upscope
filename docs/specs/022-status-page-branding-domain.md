# 022: Status page branding, custom domain, password, search engine opt-out

| | |
|---|---|
| **Status** | Done |
| **Phase** | 4 |
| **Depends on** | 021 |
| **Domain** | StatusPages |

## Goal

A status page can look like the customer's brand (logo, accent color, light or dark theme, layout),
live on their own domain (`status.acme.com`) with HTTPS, be protected with a password, and be hidden
from search engines. These match the second step of UptimeRobot's status page builder from the research.

## Decision: HTTPS for custom domains

| Option | Verdict |
|---|---|
| kamal-proxy (Rails 8 default) | Issues certificates only for hosts listed in the deploy config. Customer domains change at runtime, so it cannot serve them alone |
| **Caddy with on-demand TLS** in front of the app | **Chosen.** Caddy gets a certificate the first time a verified domain is visited. Before issuing, it asks our app `GET /internal/tls/allowed?domain=...`; only verified domains get `200` |
| Cloudflare for SaaS (custom hostnames) | Good, but ties us to one vendor and a paid add-on. Revisit at scale |

Write this as `docs/decisions/0004-caddy-on-demand-tls-for-custom-domains.md`. The production Caddy setup itself is a deploy task
outside this spec; this spec builds the app side and documents the Caddy config in `docs/deploy/custom-domains.md`.

## Out of scope

- Custom CSS and HTML. Not in v1 (XSS risk, support cost).
- Multiple languages. Not in v1.
- Hiding "Powered by Upscope" by plan. Spec 031 gates it; here the toggle exists for everyone.
- Wildcard subdomains (`acme.upscope.app`). Not in v1.

## User flow

### Branding

1. Edit a status page. New cards: "Branding" and "Layout" (the builder becomes two tabs: "Monitors" and "Settings").
2. Branding: logo upload (drag and drop), accent color, theme (Light, Dark, Follow visitor's system), homepage link ("Back to acme.com"), footer text, "Show Powered by Upscope".
3. Layout: density (Wide, Compact) and alignment (Logo on left, Logo on center), each as two picture cards like the research.
4. Save. The public page reflects it.

### Custom domain

1. Card "Custom domain": field "Domain", for example `status.acme.com`. Save.
2. The card shows: "Add this DNS record at your DNS provider: CNAME `status.acme.com` to `{STATUS_CNAME_TARGET}`", a copy button, and state "Waiting for DNS".
3. Upscope checks DNS every 10 minutes for 72 hours, or now with "Check now". When the CNAME points to us: "Verified. HTTPS will be ready within a minute of the first visit."
4. Visitors open `https://status.acme.com` and see the page. The `/status/acme` URL keeps working.

### Password

1. Toggle "Password protect", field "Password" (min 8). Save.
2. Visitors see a small password form. A correct password sets a cookie for 30 days. Changing the password logs everyone out.

### Search engines

Toggle "Allow search engines to index this page" (on). Off adds `noindex`. Password-protected pages are always `noindex`.

## Pages and UI

### Routes

Dashboard:

```ruby
resources :status_pages, except: :show do
  resource :domain_verification, only: :create, module: :status_pages
end
```

Public (`config/routes/public.rb`):

```ruby
scope module: :public do
  constraints(CustomDomainConstraint.new) do
    get "/", to: "status_pages#show", as: :custom_domain_status_page
    post "/access", to: "status_page_accesses#create", as: :custom_domain_status_page_access
  end
  post "/status/:slug/access", to: "status_page_accesses#create", as: :public_status_page_access
end

get "/internal/tls/allowed", to: "internal/tls_permissions#show"
```

`config/routes/public.rb` must be drawn **before** `config/routes/dashboard.rb` so the custom-domain root wins on customer domains. Move `draw :public` above `draw :auth` and `draw :dashboard` in `config/routes.rb`.

| Method | Path | Controller#action | Result |
|---|---|---|---|
| POST | `/status_pages/:status_page_id/domain_verification` | `Dashboard::StatusPages::DomainVerificationsController#create` | "Check now" |
| GET | `/` on a custom domain | `Public::StatusPagesController#show` | Page |
| POST | `/status/:slug/access` or `/access` on a custom domain | `Public::StatusPageAccessesController#create` | Password check |
| GET | `/internal/tls/allowed?domain=` | `Internal::TlsPermissionsController#show` | `200` if the domain is verified, else `404`. Requires `?token=` equal to `TLS_ASK_TOKEN` |

### Settings tab fields

| Field | Rules | Default |
|---|---|---|
| Logo | Active Storage attachment. PNG, JPEG or WebP only (no SVG: it can carry scripts). Max 300 KB. Shown resized to fit 400 by 100 (variant `resize_to_limit: [400, 100]`) | none |
| Accent color (`accent_color`) | `#RRGGBB` | `#5b5bf0` |
| Theme (`theme`) | `light`, `dark`, `system` | `system` |
| Homepage URL (`homepage_url`) | Optional, `http` or `https`, max 2048 | none |
| Footer text (`footer_text`) | Optional, plain text, max 200 | none |
| Show "Powered by Upscope" (`show_branding`) | Boolean | true |
| Density (`density`) | `wide`, `compact` | `wide` |
| Alignment (`alignment`) | `left`, `center` | `left` |
| Custom domain (`custom_domain`) | Optional. Lowercase host name. **Subdomains only**: at least one label before the registrable domain (checked with `Monitoring::DomainName` from spec 015), because an apex domain cannot have a CNAME. Unique across all pages. Must not be or end with our own `APP_HOST` domain | none |
| Password protect (`password_enabled`) and Password | `has_secure_password :password, validations: false`, validate min 8 when enabled and a new value is given. Blank on edit keeps the old one | off |
| Allow indexing (`search_indexing`) | Boolean | true |

### Public page changes

- `<html data-theme="light|dark">`. With `system`, a tiny inline script before CSS sets `data-theme` from `prefers-color-scheme` (allowed by CSP with a nonce). Add a light token set in `application.tailwind.css` under `[data-theme="light"]` that redefines the same color tokens from spec 001, used only by the public layout.
- Accent color sets `--color-primary` on the page with an inline `style` attribute (value validated as hex, so it is safe).
- Logo and alignment in the header. Homepage link top right.
- `compact` density: smaller rows, bars 20px high, incidents list collapsed to 5.
- Footer text above "Powered by Upscope". Branding link hidden when `show_branding` is false.
- `noindex`: `<meta name="robots" content="noindex, nofollow">` and header `X-Robots-Tag: noindex, nofollow`.

### Password page

- Same public layout, page name and logo, one password field, "View status".
- Wrong password: "Wrong password." Rate limit 10 attempts per 5 minutes per IP and page.
- Success sets an **encrypted** (`cookies.encrypted`, not just signed, so the client cannot read it), `HttpOnly`, `Secure`, `SameSite=Lax` cookie `sp_<page id>`
  with value `Digest::SHA256.hexdigest(password_digest)[0, 32]` and 30 days expiry. `show` accepts the cookie only while it matches the value for the
  current digest, so a password change invalidates old cookies. No part of the bcrypt digest leaves the server.
- Password pages and protected pages are never cached publicly: `Cache-Control: private, no-store` and no fragment cache shared between visitors (the fragment itself is the same, so keep the fragment cache but skip `expires_in public`).

## Data

### Migrations

1. Active Storage: `bin/rails active_storage:install`, then `db:migrate`. New tables, safe.
2. `AddBrandingToStatusPages`: the columns above (`accent_color`, `theme`, `homepage_url`, `footer_text`, `show_branding`, `density`, `alignment`, `search_indexing`, `password_enabled`, `password_digest`) plus:

| Column | Type | Notes |
|---|---|---|
| `custom_domain` | string | nullable |
| `domain_status` | string | `null: false, default: 'none'`. Enum `none`, `pending`, `verified`, `failed` |
| `domain_checked_at` | timestamptz | |
| `domain_verified_at` | timestamptz | |
| `domain_pending_since` | timestamptz | Start of the 72 hour window |

3. `AddIndexOnStatusPagesCustomDomain`: unique index on `lower(custom_domain)` where not null, concurrently.

### Model

- `StatusPage`: `has_one_attached :logo`, validations above, enums `theme`, `density`, `alignment`, `domain_status`.
- Changing `custom_domain` sets `domain_status = pending`, `domain_pending_since = now`, clears `domain_verified_at`. Clearing it sets `none`.
- `StatusPage.for_host(host)`: verified page with that `custom_domain` (case insensitive), cached in `Rails.cache` for 60 seconds per host (also caches "none").

### Storage

- `config/storage.yml` keeps `local` for development. Production uses S3-compatible storage: add an `amazon`-style service reading `STORAGE_*` ENV keys (bucket, region, endpoint, access key, secret) and set `config.active_storage.service` from `ACTIVE_STORAGE_SERVICE` env, default `local`. Add the keys to `.env.example`. Add the `aws-sdk-s3` gem in the `production` group only if the user chooses S3 at deploy time; until then production uses `local` with a persistent volume. Record the choice in **Implementation notes**.
- Logos are served through Active Storage proxy mode (`config.active_storage.resolve_model_to_route = :rails_storage_proxy`) so custom domains can show them without cross-origin issues.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `CustomDomainConstraint` | `app/constraints/custom_domain_constraint.rb` | `matches?(request)`: host is not `APP_HOST` and `StatusPage.for_host(host)` exists |
| `StatusPages::VerifyDomain` | `app/services/status_pages/verify_domain.rb` | Resolve the CNAME with `Resolv::DNS` (timeouts 3 s). Verified when the CNAME target equals `STATUS_CNAME_TARGET` (trailing dot ignored, case insensitive) or when the A and AAAA records equal those of `STATUS_CNAME_TARGET` (covers flattening providers). Updates status and times |
| `StatusPages::VerifyPendingDomainsJob` | `app/jobs/status_pages/verify_pending_domains_job.rb` | Every 10 minutes: verify pending domains, mark `failed` after 72 hours. Also re-checks verified domains daily; 3 failed daily checks in a row move them back to `pending` |
| `Internal::TlsPermissionsController` | `app/controllers/internal/tls_permissions_controller.rb` | Token compare with `secure_compare`. `200` only for verified domains |
| `Public::StatusPageAccessesController` | `app/controllers/public/status_page_accesses_controller.rb` | Password check, cookie, redirect back |
| `Public::StatusPagesController` | (spec 021) | Finds the page by slug or by host, enforces password, noindex, theme |

ENV keys (add to `.env.example`): `STATUS_CNAME_TARGET`, `TLS_ASK_TOKEN`.

Production `config.hosts`: if host authorization is turned on later, it must allow verified custom domains through a proc that calls `StatusPage.for_host`. Note this in `docs/deploy/custom-domains.md`.

`docs/deploy/custom-domains.md` content: DNS record for `STATUS_CNAME_TARGET`, a sample Caddyfile with `on_demand_tls { ask http://app:3000/internal/tls/allowed?token=... }` and a site block `https:// { tls { on_demand } reverse_proxy app:3000 }`, and a note that Caddy must keep its certificate storage on a persistent volume.

## Edge cases

| Case | Expected behavior |
|---|---|
| Logo is an SVG renamed to `.png` | Rejected by content type sniffing (Active Storage `content_type` from Marcel) |
| Domain `acme.com` (apex) | Invalid: "Use a subdomain like status.acme.com" |
| Domain already used by another page | "is already taken" |
| CNAME set to the wrong target | Stays pending, card shows what DNS returned |
| Not verified after 72 hours | `failed`, card shows "We could not verify the DNS record. Fix it and click Check now." Check now restarts the window |
| Caddy asks for an unverified domain | 404, no certificate issued |
| Caddy asks without the token | 404 |
| Visitor hits a custom domain with a path like `/login` | 404 on custom domains: only `/` and `/access` exist there |
| Password changed | All visitor cookies stop working |
| Accent color `red` | Invalid. Only hex |

## Security

- No SVG uploads. Size and type limits. Images served via proxy.
- Accent color and theme come from allow lists or strict formats before reaching HTML.
- The TLS ask endpoint needs a secret token and only says yes to verified domains, so attackers cannot make us issue certificates for random hosts.
- Custom domain hosts only reach public routes.
- Password cookie is encrypted, `HttpOnly`, `Secure`, bound to the current digest. Attempts are rate limited.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/status_page_spec.rb` | Extend: every new validation, domain state changes, `for_host` caching, logo type and size |
| `spec/services/status_pages/verify_domain_spec.rb` | CNAME match, flattened A record match, mismatch, NXDOMAIN (stub `Resolv::DNS`) |
| `spec/jobs/status_pages/verify_pending_domains_job_spec.rb` | Pending to verified, failed after 72 h, verified re-check demotion |
| `spec/constraints/custom_domain_constraint_spec.rb` | Matches verified hosts only, never `APP_HOST` |
| `spec/requests/internal/tls_permissions_spec.rb` | Token required, verified 200, others 404 |
| `spec/requests/public/status_pages_spec.rb` | Extend: custom host serves page, password gate, cookie works, password change invalidates, noindex header and meta, theme attribute, private cache headers when protected |
| `spec/requests/public/status_page_accesses_spec.rb` | Right and wrong password, rate limit |
| `spec/requests/dashboard/status_pages_spec.rb` | Extend: settings saved, password kept when blank, check now |
| `spec/system/status_page_settings_spec.rb` | Upload a PNG logo, pick compact and center, see them on the public page |

## Done when

- [x] Every task below is complete.
- [x] Branding and layout options change the public page in development.
- [x] Password gate works. Noindex works.
- [x] A custom domain can be verified with a stubbed DNS in tests, and served by host in request specs.
- [x] ADR 0004 and `docs/deploy/custom-domains.md` exist.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. Active Storage install, storage config, ENV keys.
2. Migrations and model changes, with specs.
3. Settings tab UI with picture cards, logo upload, password field. Request specs.
4. Light theme tokens, public page theming, density and alignment, noindex.
5. Password gate controller and cookie logic. Specs.
6. Custom domain: `VerifyDomain`, job, constraint, routes order, TLS permission endpoint. Specs.
7. ADR 0004 and deploy doc.
8. System spec.

## Open questions

None.

## Implementation notes

- **Storage choice:** production stays on `local` with a persistent volume (`ACTIVE_STORAGE_SERVICE=local`). The `s3`
  service is configured in `config/storage.yml` but the `aws-sdk-s3` gem is not added until S3 is chosen at deploy time.
- **Logos are not resized.** The `resize_to_limit` variant needs `image_processing`, which has two critical advisories
  in the locked version (1.14.0). Logos are limited to 300 KB and fitted to 400 by 100 with CSS (`object-contain`).
  When `image_processing` is upgraded to 2.x, a variant can be added back.
- Migrations `20261210200603` (Active Storage), `200604` (columns), `200605` (concurrent unique index on
  `lower(custom_domain)`), plus two columns the spec did not list: `200606` `domain_dns_answer` (what DNS returned, shown
  on the card) and `200607` `domain_failed_checks` (counts failed daily re-checks; 3 in a row demote to pending).
- The TLS ask token is `TLS_ASK_TOKEN`, as in the routes table.
- `config.x.app_hosts` lists our own hosts per environment. `StatusPage.for_host` skips them and IP addresses without a
  query, so the custom domain constraint costs nothing on normal requests.
- `draw :public` now comes right after `draw :system`. On a custom domain, a catch-all returns 404 for every path except
  Active Storage files. It has its own `CustomDomainConstraint` instance: a `constraints:` option inside a
  `constraints(...)` block replaces the block's constraint instead of adding to it.
- The password form posts without a forgery token: a token needs a session, and public pages use none. A forged post
  can only open a page whose password the forger already knows. The cookie is `Secure` in production (and on HTTPS).
- `StatusPages::DnsLookup` wraps `Resolv::DNS` so specs use `FakeDnsLookup`.
- System specs must give the browser an absolute fixture path (`file_fixture(...).expand_path`); a relative path makes
  Chrome send an empty file and the submit hangs.
