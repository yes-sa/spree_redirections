# spree_redirections on Spree 6.1 - design note

Inventory rows: 04-gemy 4.1-4.5, 02-panel F7, 03-backend A23, 01-sklep 142.

## Problem

Until Spree 5 a Rack middleware (`RedirectionsMiddleware`) ran in front of the Rails storefront and, when the
shop answered 404, looked the old URL up in the `redirections` table. In Spree 6 the shop is a Next.js app
and Rails serves only `/api/v3/*`. A Rack middleware in the backend can no longer see storefront URLs, so
the lookup has to be exposed over the API and applied by the Next.js proxy/middleware. The staff UI
(ERB under `spree_admin`) is gone; management moves to the Admin API (consumed by a `spree_dashboard` plugin).

## Decisions

* **Data model unchanged.** Table `redirections` (`store_url, old_url, new_url, http_status, external_redirection,
  created_by, deleted_by, deleted_at`, indexes, unique active `store_url + old_url`) and all existing rows stay
  as they are. No new migrations. Soft delete (archive) is kept.
* **Single store (ruling D2).** `store_url` is still the host the rule was created for. Since `Spree::CustomDomain`
  no longer exists, `Redirection#existing_store` now checks the host against `Spree::Store#url`,
  `Spree::Store#storefront_url` (www/non-www twins accepted) and `SpreeRedirections::Config.extra_hosts`
  (preference, default `[]`) for aliases such as a legacy domain. Existing rows are not touched; archiving a row
  whose `store_url` is no longer known still works (soft delete skips validations).
* **Rack middleware kept, but optional and off by default.** It still works (same code, same specs) for the case
  where the backend itself is reached on the storefront hostname (reverse proxy sending 404s to Rails).
  With the usual split (`api.` host for Rails, shop host for Next.js) it can never match, so the Verona app
  should remove it from `config/application.rb`.
* **Matching rules are shared** by the Rack middleware and the API in `SpreeRedirections::Lookup`:
  key = `path` + `?query` (trailing `/`, `?`, whitespace stripped), exact and case-sensitive on `old_url`,
  scoped to host. The one addition for Next.js: host `www.x` also matches rules stored for `x` and vice versa
  (exact host wins).
* **Redirect semantics** remain: 301/302/303, `new_url` relative or (when `external_redirection`) `https://www...`.
  Next.js answers with that status (`NextResponse.redirect(url, status)`), so SEO behaviour equals today's.
* **CSV import** exists today (`Spree::Imports::Redirections`, row processor, schema, delimiter auto-detect,
  Polish/English booleans) and is ported as is onto Spree 6's generic import pipeline; no dedicated controller
  is needed, the dashboard uses `POST /api/v3/admin/imports` with `type: "redirections"`.
  **CSV export does not exist today** and was not added (optional follow-up: `Spree::Exports::Redirections`).

## Store API v3 (Next.js)

Publishable key header `X-Spree-Api-Key`. No customer auth (works for guests on gated channels).

`GET /api/v3/store/redirections/resolve?path=/old/path&query=a%3D1&host=verona.pl`

* `path` - the visitor's path **as requested**, optionally already with `?query`; `query` - raw query string
  (optional alternative to putting it in `path`); `host` - request host (optional; omitted = all store hosts).
* 200:

```json
{ "id": "redir_xxxxxxxxxx", "store_url": "verona.pl", "old_url": "/old/path?a=1",
  "new_url": "/new/path", "http_status": 301, "external_redirection": false }
```

* 404 (`record_not_found`) when there is no active rule. Audit fields are not exposed.

`GET /api/v3/store/redirections?limit=100&page=N` - paginated list of all active rules (`{data, meta}`), for
building/refreshing a full redirect map instead of per-request lookups.

## Admin API v3 (dashboard plugin)

Secret key or admin JWT; permission scope `redirections` (`read_redirections` / `write_redirections`),
registered in the permission catalog (group `settings`), so it can be granted to staff roles and API keys.
Staff roles are unchanged: grant `write_redirections` to whoever could `manage` redirections before.

| Method | Path | Notes |
| --- | --- | --- |
| GET | `/api/v3/admin/redirections` | active rules; `?with_archival=true` lists archived; Ransack `q[old_url_cont]=`, `q[store_url_eq]=`, `q[http_status_eq]=`, `q[external_redirection_eq]=`, `q[created_by_cont]=`, `sort=-created_at`; pagination `page`, `limit` |
| GET | `/api/v3/admin/redirections/:id` | prefixed id `redir_...` (same ids the 5.x port emitted) |
| POST | `/api/v3/admin/redirections` | `store_url, old_url, new_url, http_status (301/302/303), external_redirection`; `created_by` is set from the caller |
| PATCH | `/api/v3/admin/redirections/:id` | same fields |
| DELETE | `/api/v3/admin/redirections/:id` | archives (soft delete), records `deleted_by`; 204 |
| POST | `/api/v3/admin/imports` | `type: "redirections"`, `attachment_signed_id` (CSV uploaded via `/admin/files`), then `PATCH /imports/:id/complete_mapping`; columns `store_url, old_url, new_url, http_status, external_redirection` |

Validation errors (relative-URL format, no `admin` in either URL, `https://www.` for external targets,
uniqueness of active `store_url + old_url`, unknown host) come back as standard 422 with field errors, with the
same Polish/English messages as before.

## Removed from the gem

ERB views, Stimulus/importmap assets, `Spree::Admin::RedirectionsController`, admin routes, settings nav entry,
`Spree.storefront.partials.head` hook, import view overrides, `spree_multi_store` / `spree_custom_domains` /
`spree_admin` dependencies. Dashboard UI (list/form/import wizard/archive toggle) is a TypeScript plugin task
(02-panel F7), not part of this gem.

## Open items

* Dashboard plugin (UI) - not built here.
* Optional CSV export (not existing today).
* Verona data: check that `redirections.store_url` values match the store's host(s) (see SPREE6-HOST.md).
