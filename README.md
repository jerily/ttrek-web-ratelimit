# Rate limiting

The host supplies the policy and mounts the limiter after the request monitor. Generated apps cannot enable, disable or configure it. The mount procedure, decision and widget preparation run in fresh safe interpreters. The host exposes a scoped `cache` command and a `request_bucket` command that returns an opaque identifier for the current client or authenticated session.

```tcl
package require ttrek-web-ratelimit 0.4.0
set cache [::ttrek::web::adapters::cache_binding $backend $app_id r]
set settings [dict create ip_limit 100 window_seconds 60 session_limit 0 \
    route_limits {{"POST /contact":{"ip_limit":5,"window_seconds":300}}}]
set service [::ttrek::web::ratelimit::mount $router -cache $cache -settings $settings -user $accounts]
```

Global limits apply to all requests. A rule keyed by HTTP method and mounted route pattern also applies to matching requests. Each rule accepts `ip_limit` and `session_limit` from 0 to 5,000 and `window_seconds` from 1 to 86,400. Zero disables a limit. The defaults allow 100 requests per IP address each minute. A session limit counts only authenticated sessions. Omit `-user` for a host without accounts.

Workers share an atomic sliding window for each expiring bucket. A rejection returns HTTP 429 with `Retry-After`. A cache failure returns HTTP 503 for requests that need a limit check.

The `ratelimit/policy` widget requires `ratelimit.view` and lists the effective global and per-route rules.
