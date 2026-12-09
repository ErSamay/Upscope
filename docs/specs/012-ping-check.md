# 012: Ping check

| | |
|---|---|
| **Status** | Done |
| **Phase** | 2 |
| **Depends on** | 011 |
| **Domain** | Monitoring |

## Goal

A user can watch a server by host name or IP with ICMP ping. The monitor is up when one echo reply
comes back within the timeout. This adds the first "host" target type, which spec 013 reuses.

## Out of scope

- Packet loss percentage and several packets per run. Not in v1. One packet per run, with the status machine's re-check as confirmation.
- Traceroute. Not in v1.

## User flow

1. "New monitor", picks "Ping". Form: Host (`example.com` or `203.0.113.10`), friendly name, interval, timeout, notify.
2. Saves. Runs like other types. Fails with "No ping reply" or "Host not found".

## Pages and UI

### Type registry line

```ruby
Type.new(key: "ping", label_key: "checks.types.ping.label", description_key: "checks.types.ping.description",
         icon: "signal", settings_class: "Check::Settings::Ping", checker_class: "Monitoring::Checkers::PingChecker", target_kind: :host)
```

Label "Ping". Description "Check that a server answers ping (ICMP)."

### Form

- For `target_kind: :host` the target field label is "Host" with hint "A domain name or IP address, without http://".
  Put the label and hint choice in the common form, keyed on `check.check_type.target_kind`.
- `settings/_ping.html.erb` is empty (no extra fields).
- `TIMEOUTS` for ping are the same list. A ping rarely needs more than 5 seconds; the default stays 30 for one shared rule, and the hint says "5 seconds is enough for most servers."

### List and detail

The list "Type" badge shows "Ping". The detail page target is plain text, not a link, for host types.

### Copy

Type label and description, Host label and hint, error labels below.

## Data

No schema change.

| Class | File | Attributes |
|---|---|---|
| `Check::Settings::Ping` | `app/models/check/settings/ping.rb` | None |

### `HostValidator`

`app/validators/host_validator.rb`, used for `target_kind: :host` (wire it in `Check::TypedSettings`):

1. Strip. Max 253 characters.
2. Reject anything with a scheme, `/`, `@`, spaces or a port (`:` is allowed only inside an IPv6 literal).
3. Accept an IPv4 or IPv6 literal (`IPAddr.new` succeeds), or a host name: labels of 1 to 63 characters, letters, digits and hyphens, not starting or ending with a hyphen, at least one dot.
4. Same private and local rules as `UrlValidator` (spec 004), through `Monitoring::BlockedNetworks`, unless `ALLOW_PRIVATE_TARGETS=true`.

Move the shared "local name" rule (`localhost`, `.local`, `.internal`, `.localhost`) into `Monitoring::BlockedNetworks.local_name?(host)` and use it from both validators.

## Backend

| Class | File | Responsibility |
|---|---|---|
| `Monitoring::Checkers::PingChecker` | `app/services/monitoring/checkers/ping_checker.rb` | Resolve, run one ping, map to an outcome |
| `Monitoring::Ping::Command` | `app/services/monitoring/ping/command.rb` | Builds the argument array for the current platform |
| `Monitoring::Ping::Runner` | `app/services/monitoring/ping/runner.rb` | Runs the command with a hard timeout, returns exit status and output |
| `Monitoring::Ping::Parser` | `app/models/monitoring/ping/parser.rb` | Pure: reads the round trip time from output |

### Command

Always an argument **array**, never a shell string. The target is the **resolved IP** from `TargetGuard` (spec 005), never the user text.

| Platform | IPv4 | IPv6 |
|---|---|---|
| Linux (iputils) | `["ping", "-n", "-c", "1", "-W", seconds, ip]` | `["ping", "-6", "-n", "-c", "1", "-W", seconds, ip]` |
| macOS (development) | `["ping", "-n", "-c", "1", "-W", milliseconds, ip]` | `["ping6", "-n", "-c", "1", ip]` (relies on the runner timeout) |

Detect the platform with `RUBY_PLATFORM.include?("darwin")`.

### Runner

- `Open3.popen2e(*argv)`, then wait on the process thread with `wait_thr.join(timeout + 2)`.
- If it does not finish: `Process.kill("KILL", pid)`, reap it, return `:timeout`.
- Returns `{ exit_status:, output:, elapsed_ms: }`. Output capped at 4 KB.
- No `Timeout.timeout` (unsafe with threads).

### Parser

- Finds `time=12.3 ms` (also `time<1 ms`, which counts as 1) in the output. Returns integer ms, rounded, or `nil`.

### Checker

| Situation | Outcome |
|---|---|
| `TargetGuard` raises `DnsFailure` | fail `dns_failure` |
| `TargetGuard` raises `BlockedTarget` | fail `blocked_target` |
| Runner `:timeout` or exit status not 0 | fail `no_ping_reply` |
| Exit 0 and a time parsed | pass with `response_time_ms` |
| Exit 0 and no time parsed | pass with `response_time_ms: nil` and a warning log |
| `Errno::ENOENT` (no `ping` binary) | **raise**. This is a server setup bug, not a target failure |

`details`: `{ resolved_ip: }`. Add `no_ping_reply` ("No ping reply") to `Monitoring::ErrorCodes`.

### Production image

In `upscope-app/Dockerfile`, add `iputils-ping` to the runtime `apt-get install` line. Debian's package gives `ping` the
`cap_net_raw` file capability, so it works as the non-root `rails` user. Docker keeps `NET_RAW` in its default capabilities.
Add a note to `docs/architecture.md` "Deploy notes" (create the section) that the jobs container must keep `NET_RAW`.

## Edge cases

| Case | Expected behavior |
|---|---|
| Host `https://example.com` | Invalid: "must be a host name or IP, without http://" |
| Host `example.com:8080` | Invalid (ports are for spec 013) |
| Host resolves to private IP | Fail `blocked_target`, no ping sent |
| Host blocks ICMP but website works | Down. Hint on the type card explains: "Some servers block ping. Use HTTP for websites." |
| `ping` hangs | Killed after timeout plus 2 seconds |
| Many ping checks at once | Each is one short process. Thread count from spec 005 limits how many run together |

## Security

- No shell. Argument array only. The IP comes from our resolver, not the user string.
- SSRF rules apply to ping too.

## Tests

| Spec file | What it proves |
|---|---|
| `spec/validators/host_validator_spec.rb` | Valid names and IPs, every rejection rule, env override |
| `spec/services/monitoring/ping/command_spec.rb` | Linux and macOS arrays for v4 and v6 (stub platform) |
| `spec/models/monitoring/ping/parser_spec.rb` | Linux and macOS sample outputs, `time<1`, no match |
| `spec/services/monitoring/ping/runner_spec.rb` | Uses `sleep` and `true` commands to prove the kill path and the normal path. No real ping |
| `spec/services/monitoring/checkers/ping_checker_spec.rb` | Every row of the checker table, runner stubbed |
| `spec/requests/dashboard/checks_spec.rb` | Extend: create ping monitor, invalid host 422 |

## Done when

- [x] Every task below is complete.
- [x] In development, a ping monitor for a public host goes up, and one for an unreachable IP (for example `203.0.113.1`, TEST-NET) goes down.
- [x] The Dockerfile installs `iputils-ping`.
- [x] All tests listed above exist and pass.
- [x] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `HostValidator` and the shared local-name helper, with specs. Host target in `TypedSettings` and the form.
2. `Command`, `Runner`, `Parser`, with specs.
3. `PingChecker`, settings class, registry line, error code, copy. Specs.
4. Dockerfile and deploy note.

## Open questions

None.

## Implementation notes

- **`203.0.113.1` cannot be saved by default:** it is in `Monitoring::BlockedNetworks`, so `HostValidator` refuses it.
  With `ALLOW_PRIVATE_TARGETS=true` it saved and went down with `no_ping_reply` (checked in development).
  `8.8.8.8` and `one.one.one.one` went up (23 and 27 ms). On macOS, `ping` is `/sbin/ping` with `-W` in milliseconds, and exits 2 without a reply.
- **Type card hint:** "Some servers block ping. Use HTTP for websites." is the second sentence of the ping description.
- **Ping timeout hint** is a separate copy key (`timeout_hint_ping`), chosen in the form for ping checks.
- **`Check#display_target`** is the target as people read it. Lists, the detail page, incidents and alert emails use it.
  The detail page links the target only for URL types.
- **Host error messages:** `host_invalid` and `host_port` are new. A private host reuses `url_private`. A full message would start
  with the attribute name "URL", but check forms show only the message, so this is not visible. Revisit with the API (spec 030).
- **Runner:** `GRACE_SECONDS` is a constant (2), so the kill test stubs it to 0 and finishes in about 1 second.
- **Dockerfile:** `iputils-ping` is added. The image was not built in this spec.
