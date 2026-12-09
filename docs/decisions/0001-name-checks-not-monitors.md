# 0001. Name monitors `Check`, not `Monitor`

**Status:** Accepted

**Date:** 2026-12-07

## Context

Upscope monitors websites, servers and jobs. The natural model name is `Monitor`.
Ruby's standard library already defines a top-level `Monitor` class (thread
synchronization). A model with the same name would clash with it or behave
in confusing ways.

## Decision

- A configured monitor is a `Check`.
- Each run of a check is a `CheckResult`.
- The UI can still say "monitor" to users. Only code names change.

## Consequences

- No clash with Ruby's `Monitor`.
- Code names differ from some UI text. Keep this file as the reference.
