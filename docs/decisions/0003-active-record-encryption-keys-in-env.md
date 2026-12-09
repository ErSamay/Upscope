# 0003: Active Record encryption keys live in ENV

| | |
|---|---|
| **Status** | Accepted |
| **Date** | 2026-12-10 |
| **Spec** | 016 |

## Context

Monitor secrets (request headers, body, basic auth password, and later chat webhook URLs) are stored encrypted with
Active Record encryption. It needs three keys: a primary key, a deterministic key and a key derivation salt.
Rails usually keeps them in encrypted credentials.

## Decision

The keys come from ENV: `AR_ENCRYPTION_PRIMARY_KEY`, `AR_ENCRYPTION_DETERMINISTIC_KEY` and
`AR_ENCRYPTION_KEY_DERIVATION_SALT`, read in `config/application.rb`.

- Deploys already pass every secret through ENV (database, SMTP, app host), so this adds no new mechanism.
- Development keys are generated with `bin/rails db:encryption:init` into `upscope-app/.env` (git ignored).
- Tests use fixed keys in `config/environments/test.rb`. They protect nothing and may be committed.
- Production refuses to boot without the keys (`config/initializers/encryption_keys.rb`).

## Consequences

- Losing the keys makes encrypted data unreadable. Back them up together with the database backups, stored apart from them.
- Rotating keys follows the Active Record encryption guide (add the new primary key first, keep the old one for reading).
