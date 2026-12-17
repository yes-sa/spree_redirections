# Host changes for spree_redirections 6.x

## Verona backend (Rails, Spree 6.1.1)

1. `Gemfile`: `gem 'spree_redirections', github: 'yes-sa/spree_redirections', branch: 'spree-6'` (after merge: the
   release branch). Spree must be `~> 6.1`; the gem no longer needs `spree_multi_store`, `spree_custom_domains`,
   `spree_admin`.
2. `config/application.rb`: remove `require 'middleware/spree_redirections/redirections_middleware'` and
   `config.middleware.insert_after 0, RedirectionsMiddleware`. (Keep only if the backend is exposed on the
   storefront hostname.)
3. Migrations: none new. The existing `redirections` table (with its three engine migrations already installed
   in `db/migrate`) is used as is. Do not re-run `railties:install:migrations` blindly; the copies are identical.
4. Hosts: set the hosts used in existing rows. Rule `store_url` values must match `Spree::Store#url` /
   `storefront_url` (www twin accepted) or be listed as aliases, e.g. in an initializer:

   ```ruby
   Rails.application.config.after_initialize do
     SpreeRedirections::Config.extra_hosts = %w[verona.pl www.verona.pl]  # only if differing from the store's URL
   end
   ```

   Aggregate check before cutover (`rails runner`): count of active rows whose `store_url` is not in
   `SpreeRedirections::Hosts.known` and not a www twin of one. Only affects editing/importing; the lookup API
   itself matches the stored value against the request host, so rows keep working.
5. Permissions: grant `read_redirections` / `write_redirections` to the staff roles that could manage
   redirections (D13: same people as today) and mint a secret key with them if an integration needs it.
6. `config/initializers/development_url_fix.rb` / `SERVER_NAME_IMITATION`: only relevant to the Rack middleware;
   drop together with it.
7. Dashboard: the `spree_dashboard` plugin for redirections (list, form, archive, import wizard) consumes the
   Admin API in SPREE6.md. Settings navigation entry is the plugin's job.

## Next.js storefront

Env: `SPREE_API_URL`, publishable key (already used by `@spree/sdk`).

Request shape (per visitor request that is not a first-class route, or on `not-found` fallback via proxy):

```
GET {SPREE_API_URL}/api/v3/store/redirections/resolve?path=<pathname>&query=<search without ?>&host=<request host>
X-Spree-Api-Key: <publishable key>
```

* `pathname` is the path **as the visitor typed it, before any `/{country}/{locale}` rewriting** (rules were
  created against today's URLs, ruling D5). Use `x-forwarded-host`/`host` for `host`.
* 200 -> `NextResponse.redirect(new URL(body.new_url, request.url), body.http_status)` (301/302/303; for
  `external_redirection` the target is an absolute `https://www...` URL). 404 -> continue normally.
* Skip `/_next`, static assets, `/api`, and paths that Next.js itself serves (check the route first, resolve
  only misses - this reproduces "only when the shop would return 404").

Sketch for `src/proxy.ts` (Next 16; `middleware.ts` in earlier versions):

```ts
const res = await fetch(
  `${process.env.SPREE_API_URL}/api/v3/store/redirections/resolve?` +
    new URLSearchParams({ path: pathname, query: search.replace(/^\?/, ''), host }),
  { headers: { 'X-Spree-Api-Key': process.env.SPREE_PUBLISHABLE_KEY! }, next: { revalidate: 300 } },
)
if (res.ok) {
  const r = await res.json()
  return NextResponse.redirect(new URL(r.new_url, request.url), r.http_status)
}
```

Alternative for very high traffic: periodically fetch `GET /api/v3/store/redirections?limit=100&page=N` (all
pages), keep an in-memory/edge map keyed by `store_url + old_url` and answer from it; `revalidate` ~60 s keeps
staff edits near-live. Match key = `pathname + (search ? '?' + query : '')` with trailing `/`, `?`, whitespace
stripped, exact and case-sensitive.

Also needed (not stored in the table, 01-sklep 142): rules for URLs that change structurally in Next.js
(`/t/*`, `/posts/*`, etc.) belong in `next.config` `redirects()` or as seeded `redirections` rows.
