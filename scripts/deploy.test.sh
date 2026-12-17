#!/usr/bin/env bash
# Checks that `just deploy` only reaches `compose up` when every guard passes,
# against a stand-in for the server's Docker daemon.
# Run from the repo root: bash scripts/deploy.test.sh
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/repo" "$work/bin"
cp -r "$repo_root/justfile" "$repo_root/infra" "$repo_root/envs" "$work/repo/"
rm -f "$work/repo"/envs/*/.env
echo "SECRET=1" >"$work/repo/envs/prod/.env"
# Same as prod, except that its overlay keeps the base .localhost domain.
cp -r "$work/repo/envs/prod" "$work/repo/envs/nodomain"
sed -i '/^    labels:$/d; /^      caddy: /d' "$work/repo/envs/nodomain/compose.yml"

# Stands for the server's Docker daemon: logs each call, answers `info`, lists
# the proxy only when DOCKER_STUB_STAMP is the stamp asked for, and hands
# `compose … config` to the real docker CLI (no daemon needed for it).
export DOCKER_STUB_LOG="$work/docker.log" DOCKER_STUB_REAL
DOCKER_STUB_REAL=$(command -v docker)
cat >"$work/bin/docker" <<'SH'
#!/usr/bin/env bash
echo "$*" >>"$DOCKER_STUB_LOG"
[ "$1" != --context ] || shift 2
case "$1" in
  info) ;;
  ps) [ "$*" != "ps -q --filter label=hubbify.server=$DOCKER_STUB_STAMP" ] || echo 0123456789ab ;;
  compose) [[ " $* " != *" config "* ]] || exec "$DOCKER_STUB_REAL" "$@" ;;
  *) echo "docker stub: unsupported: $*" >&2; exit 2 ;;
esac
SH
chmod +x "$work/bin/docker"
export PATH="$work/bin:$PATH" DOCKER_STUB_STAMP=myvps

# GitHub runners export CI=true, which skips the PROTECTED prompt.
ci_deploy() { (cd "$work/repo" && CI=true just deploy "$@"); }
manual_deploy() { (cd "$work/repo" && unset CI && just deploy "$@"); }
check() {
  local description=$1
  shift
  if "$@" >"$work/output" 2>&1; then echo "ok   $description"; else
    echo "FAIL $description"
    cat "$work/output"
    exit 1
  fi
}
# Runs a deploy that must fail with the given message and never reach `up`.
refuses() {
  local description=$1 message=$2
  shift 2
  rm -f "$DOCKER_STUB_LOG"
  if "$@" >"$work/output" 2>&1; then
    echo "FAIL $description (it succeeded)"
    cat "$work/output"
    exit 1
  fi
  if ! grep -q -- "$message" "$work/output" || grep -q ' up ' "$DOCKER_STUB_LOG" 2>/dev/null; then
    echo "FAIL $description"
    cat "$work/output" "$DOCKER_STUB_LOG" 2>/dev/null
    exit 1
  fi
  echo "ok   $description"
}

check "a deploy with every guard passing succeeds" ci_deploy prod
check "and runs up through the env's context, waiting for health" \
  grep -qxE -e '--context myvps compose .* up -d --build --wait' "$DOCKER_STUB_LOG"
check "and runs it only once" test "$(grep -c ' up ' "$DOCKER_STUB_LOG")" = 1

refuses "an unknown env is refused" "Unknown env 'nope'" ci_deploy nope
refuses "a local env is refused" "has no server.conf" ci_deploy local
refuses "an overlay that keeps the .localhost domain is refused" "doesn't override the .localhost domain" ci_deploy nodomain
refuses "a protected env is refused on a wrong typed answer" "Aborted." manual_deploy prod <<<wrong
DOCKER_STUB_STAMP=other
refuses "a server stamped with another name is refused" "is not stamped 'myvps'" ci_deploy prod
DOCKER_STUB_STAMP=myvps
rm "$work/repo/envs/prod/.env"
refuses "a missing .env is refused" "envs/prod/.env is missing or empty" ci_deploy prod

echo "All checks passed."
