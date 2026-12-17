# Agent guide

Docker-compose project template for hosting behind the
[hubbify](https://github.com/rijuma/hubbify) Caddy proxy. Same proxy locally
and remotely; routing comes only from container labels.

## Commands

Everything goes through `just` (run `just` to list). Every recipe takes an
environment name — a folder under `envs/` — defaulting to `local`: `just dev`,
`just up`, `just logs prod`, `just ps stg`, `just sh prod web`. An env folder
with a `server.conf` is a remote target reached through the docker SSH
context it declares; `just deploy <env>` is the only recipe that touches a
server, and `up`/`dev`/`stop`/`down` refuse remote envs. Nothing runs server-side.

## Hard rules

- **Two routing labels, three flat extras.** Routing is declared as
  `caddy: <domain>` + `caddy.reverse_proxy: '{{upstreams <port>}}'` in
  `infra/compose.yml` (local `.localhost` domain). Each remote env's
  `envs/<env>/compose.yml` overrides only the `caddy` label with the real
  domain. An env that needs a guard at the proxy may add, in its own overlay
  (or in the base when every env needs them), `caddy.basic_auth.<user>` (a
  `caddy hash-password` hash read from the env's secrets through compose
  interpolation, never committed), `caddy.header.<Name>` and `caddy.respond`.
  Never add other `caddy.*` labels — anything fancier belongs in the hosting
  server's `servers/<name>/caddy/Caddyfile` in the hubbify repo, not here.
- **The local domain is the baseline.** Bare compose runs must serve
  `.localhost`; real domains exist only in remote env overlays (`deploy`
  refuses a merged config that still carries a `.localhost` domain).
- **Deploys fail closed.** `deploy` requires the env's `server.conf`, aborts
  when `envs/<env>/.env` is missing or empty, and aborts unless the server
  behind the context carries the matching `hubbify.server: <SERVER_NAME>`
  stamp. `PROTECTED=true` envs ask for typed confirmation (skipped in CI,
  where GitHub environment protection rules are the gate). Never weaken or
  bypass these guards.
- **Isolation:** only the web-facing service joins the external `proxy`
  network. Databases and workers stay on the default network. Never publish
  host ports (dev-only exceptions live in `envs/local/compose.yml`).
- **Secrets:** each env's secrets live in `envs/<env>/.env` (gitignored).
  Local ones are hand-written; remote ones are the `ENV_FILE` secret of the
  GitHub environment that deploys the folder (same name, or the `ENV=` in
  its `server.conf`), written by the Deploy workflow on the runner;
  `just gh-set-env <env>` sets that secret from a local `envs/<env>/.env`. Secrets never go in compose files or commits.

## Conventions

- Compose layering: `infra/compose.yml` holds only what is true in every
  env; `envs/<env>/compose.yml` is that env's delta. Services that differ
  per env (databases) are declared in the overlays that need them — an
  overlay can add and override, but not remove (`!reset null` is the escape
  hatch). Deploys always pass base + overlay.
- Each env runs as compose project `<project>-<env>` (override with
  `COMPOSE_PROJECT` in `server.conf`), so envs can share a server.
- After editing any `.md` file, run `npx prettier --write` on it.
