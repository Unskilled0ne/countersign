> **Moved.** This guard is now `countersign` in [appsec-gates](https://github.com/Unskilled0ne/appsec-gates), alongside the other application-security guards and an AST scanner. This repository is archived.

# countersign

**A session-bound CSRF token, proven both ways in CI: a forged cross-site request is rejected, a legitimate one passes.**

Cross-Site Request Forgery rides the victim's own cookies: an attacker's page
fires a state-changing request to your site, the browser attaches the session
cookie, and the action looks authentic. The defence is a secret the attacker's
page cannot read or guess — a synchronizer token bound to the session.
`countersign` shows the forgery **succeeding** against a naive handler, then
shows the token check rejecting it — on every push.

```
accept_unsafe(victim, token=None)             ─► action performed          → CSRF (the risk)
accept_safe(  victim, token=None)             ─► rejected                   → BLOCK (no token)
accept_safe(  victim, token="deadbeef")       ─► rejected                   → BLOCK (garbage)
accept_safe(  victim, token=for_attacker)     ─► rejected                   → BLOCK (wrong session)
accept_safe(  victim, token=tampered)         ─► rejected                   → BLOCK (tampered)
accept_safe(  victim, token=correct)          ─► action performed          → ALLOW (legit)
```

## How it works

[`countersign.py`](countersign.py):

- **`issue_token(session_id, secret)`** — `HMAC-SHA256(secret, session_id)`. The
  token is bound to the session and unforgeable without the server-side secret.
- **`accept_safe`** — recomputes the expected token and compares it with
  `hmac.compare_digest` (constant time, so a wrong token can't be guessed byte
  by byte). A missing, empty, garbage, cross-session or tampered token all fail.
- **`accept_unsafe`** — performs the action with no check, included only to
  demonstrate the CSRF in the tests.

## Run it

Requires Docker.

```bash
bash tests/run_csrf.sh
```

Expected tail:

```
 countersign csrf: 7 passed, 0 failed
```

## Layout

```
countersign.py             issue_token + accept_safe (HMAC, constant-time) + accept_unsafe (the demo)
tests/test_countersign.py  the two-way proof (forgery succeeds naively, then rejected; legit accepted)
tests/run_csrf.sh          runs it in a pinned Python image
.github/workflows/         CI: the CSRF proof + shellcheck
```

## Limits (what this does and does not prove)

- **The token must reach the server out of the ambient-cookie path.** Send it in
  a form field or request header that the page sets from its own token — not in
  a cookie the browser attaches automatically, or the attacker gets it for free.
  (The double-submit-cookie variant works only if the cookie value is also
  reflected into a header the attacker can't set cross-origin.)
- **This checks the token, not everything else.** Pair it with `SameSite`
  cookies (see the companion `wafer` repo) as defence in depth, and don't rely
  on CSRF tokens for endpoints that should be idempotent GETs.
- **Rotate and scope the secret.** A leaked signing secret forges every token;
  keep it server-side only and rotate it. Per-session or per-form tokens further
  limit blast radius.
- **CORS is a separate control.** CSRF protection does not replace a correct
  cross-origin policy for APIs read by JavaScript (see the companion `palisade`
  repo).

## License

MIT — see [LICENSE](LICENSE).
