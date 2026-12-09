# 013: Port check

| | |
|---|---|
| **Status** | Done |
| **Phase** | 2 |
| **Depends on** | 012 |
| **Domain** | Monitoring |

## Goal

A user can check that a TCP port is open on a host, for example a database, mail server or SSH.
The monitor is up when a TCP connection opens within the timeout.

## Out of scope

- UDP. Not in v1 (no reliable generic answer).
- Talking a protocol after connecting (SMTP banner, TLS handshake). Not in v1.

## User flow

1. "New monitor", picks "Port". Form: Host, Port (a preset list plus "Custom"), friendly name, interval, timeout, notify.
2. Saves. Fails with "Connection refused" or "Timeout" when the port is closed or filtered.

## Pages and UI

### Type registry line

`key: "port"`, icon `server`, settings `Check::Settings::Port`, checker `Monitoring::Checkers::PortChecker`, `target_kind: :host`.
Label "Port". Description "Check that a TCP port accepts connections." Copy icon `server`.

### Form (`settings/_port.html.erb`)

| Field | Input | Rules |
|---|---|---|
| Port preset (`settings.preset`) | Select: HTTP (80), HTTPS (443), FTP (21), SSH (22), SMTP (25), SMTP SSL (465), SMTP submission (587), POP3 (110), IMAP (143), IMAPS (993), MySQL (3306), PostgreSQL (5432), Redis (6379), Custom | Required |
| Port (`settings.port`) | `number_field` | Required, 1 to 65535. Shown only when preset is Custom (Stimulus `checks--port-preset`). When a preset is chosen, the server sets `port` from it |

The list of presets is a constant `Check::Settings::Port::PRESETS` (`{ "http" => 80, ... }`). Labels in copy.

### List and detail

Target shows as `host:port` (IPv6 as `[addr]:port`). Type badge "Port".

## Data

| Class | File | Attributes | Validations |
|---|---|---|---|
| `Check::Settings::Port` | `app/models/check/settings/port.rb` | `preset` (string, default `"custom"`), `port` (integer) | `preset` in `PRESETS.keys + ["custom"]`. If not custom, `port` is set from the preset before validation. `port` in `1..65535` |

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Monitoring::Checkers::PortChecker` | `app/services/monitoring/checkers/port_checker.rb` | Resolve, connect, close, map to outcome |

### `PortChecker#call`

1. `ip = TargetGuard.new(check.target).resolve!` (DNS and SSRF rules from spec 005).
2. Start the monotonic clock. `Socket.tcp(ip.to_s, port, connect_timeout: check.timeout_seconds) { }` (block closes the socket).
3. Pass with `response_time_ms` = connect time.
4. Map errors: `Errno::ETIMEDOUT`, `IO::TimeoutError` to `timeout`. `Errno::ECONNREFUSED` to `connection_refused`. `Errno::EHOSTUNREACH`, `Errno::ENETUNREACH` to `connection_refused` with the message. `DnsFailure`, `BlockedTarget` as in spec 012.
5. `details`: `{ resolved_ip:, port: }`.

Check which exception `Socket.tcp` raises on `connect_timeout` in Ruby 3.4 (`Errno::ETIMEDOUT` or `IO::TimeoutError`) and map both.

## Edge cases

| Case | Expected behavior |
|---|---|
| Port 0 or 70000 | Invalid |
| Preset "SSH" with a tampered `port=23` | Port saved as 22 |
| Firewall drops packets | `timeout` after the timeout |
| Host resolves to private IP | `blocked_target` |
| Port open, service broken | Up. This type checks the port only. The type description says so |

## Security

- SSRF rules apply. Private ranges blocked. No data is sent after connecting.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/models/check/settings/port_spec.rb` | Presets set the port, custom range, invalid preset |
| `spec/services/monitoring/checkers/port_checker_spec.rb` | Open port (a local `TCPServer` with `ALLOW_PRIVATE_TARGETS` in the example), refused (closed local port), timeout (stub `Socket.tcp`), DNS and blocked cases |
| `spec/requests/dashboard/checks_spec.rb` | Extend: create port monitor with preset and custom |
| `spec/system/port_check_spec.rb` | Custom port field shows and hides with the preset |

## Done when

- [x] Every task below is complete.
- [x] A port monitor on `example.com:443` is up and on a closed port is down in development.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `Check::Settings::Port`, with spec.
2. `PortChecker`, registry line, icon, copy, with spec.
3. Form partial, `checks--port-preset` controller, target display. Request and system specs.

## Open questions

None.

## Implementation notes

- **Timeout exception checked:** on Ruby 3.4.13, `Socket.tcp(..., connect_timeout:)` raises `Errno::ETIMEDOUT`
  ("user specified timeout"). `IO::TimeoutError` is mapped too. `Errno::ECONNRESET` maps to `connection_reset`.
- **Preset wins:** `Check::Settings::Port#port` returns the preset's port when a preset is chosen, so a tampered port is ignored.
  `to_h` stores that port.
- **Default name** for a host type is `display_target`, so a port monitor is named `host:port` by default.
- **The port field** is visible when the preset is Custom, also after a 422, through the `checks--port-preset` controller and server markup.
- **Manual run in development:** `example.com:443` went up (21 ms); `example.com:81` went down with Timeout.
