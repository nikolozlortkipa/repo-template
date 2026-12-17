#!/usr/bin/env bash
# Runs the project's basic checks. It detects the stack and skips anything that isn't there.
#
#   .github/scripts/ci.sh            run the checks with what is already installed
#   .github/scripts/ci.sh --install  install dependencies first (CI does this)
#
# Node:   lint, typecheck, test, build (each only if package.json has that script)
# Python: pytest (if there are tests)
# Go:     go vet, go test
# Rust:   cargo test
# Other:  `make test` if a Makefile has a test target and nothing above matched
set -euo pipefail

cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
export CI=true

install=false
[[ "${1:-}" == "--install" || "${GITHUB_ACTIONS:-}" == "true" ]] && install=true

ran=false
step() {
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then echo "::group::$*"; else echo "==> $*"; fi
  "$@"
  [[ "${GITHUB_ACTIONS:-}" == "true" ]] && echo "::endgroup::"
  ran=true
}
has() { command -v "$1" >/dev/null 2>&1; }

# ---------- Node / Bun ----------
if [[ -f package.json ]]; then
  if [[ -f bun.lock || -f bun.lockb ]]; then pm=bun
  elif [[ -f pnpm-lock.yaml ]]; then pm=pnpm
  elif [[ -f yarn.lock ]]; then pm=yarn
  else pm=npm
  fi

  if [[ "$pm" == pnpm || "$pm" == yarn ]] && ! has "$pm"; then
    corepack enable 2>/dev/null || npm install -g "$pm"
  fi

  if $install; then
    case "$pm" in
      bun)  step bun install --frozen-lockfile ;;
      pnpm) step pnpm install --frozen-lockfile ;;
      yarn) if [[ "$(yarn --version)" == 1.* ]]; then step yarn install --frozen-lockfile; else step yarn install --immutable; fi ;;
      npm)  if [[ -f package-lock.json ]]; then step npm ci; else step npm install; fi ;;
    esac
  fi

  for script in lint typecheck test build; do
    cmd=$(node -e "const s=(require('./package.json').scripts||{})['$script'];process.stdout.write(s||'')")
    [[ -z "$cmd" || "$cmd" == *"no test specified"* ]] && continue
    step "$pm" run "$script"
  done
fi

# ---------- Python ----------
if [[ -f pyproject.toml || -f setup.py || -f requirements.txt ]]; then
  py=$(command -v python || command -v python3)
  has_tests=false
  if [[ -d tests || -d test ]] || [[ -n "$(git ls-files '*test_*.py' '*_test.py' 2>/dev/null | head -1)" ]]; then
    has_tests=true
  fi

  if [[ -f uv.lock ]] && has uv; then
    $install && step uv sync --all-extras
    $has_tests && step uv run pytest
  else
    if $install; then
      [[ -f requirements.txt ]] && step "$py" -m pip install -r requirements.txt
      [[ -f requirements-dev.txt ]] && step "$py" -m pip install -r requirements-dev.txt
      # Install the package itself only if it is one (pyproject.toml may hold just tool config).
      if [[ -f setup.py ]] || grep -qE '^\[(project|tool\.poetry)\]' pyproject.toml 2>/dev/null; then
        step "$py" -m pip install -e ".[test,dev]"
      fi
      $has_tests && step "$py" -m pip install pytest
    fi
    $has_tests && step "$py" -m pytest
  fi
fi

# ---------- Go ----------
if [[ -f go.mod ]]; then
  step go vet ./...
  step go test ./...
fi

# ---------- Rust ----------
if [[ -f Cargo.toml ]]; then
  if [[ -f Cargo.lock ]]; then step cargo test --locked; else step cargo test; fi
fi

# ---------- Fallback: Makefile ----------
if ! $ran && [[ -f Makefile ]] && grep -qE '^test:' Makefile; then
  step make test
fi

if ! $ran; then
  msg="No tests or checks found. Add a test script (package.json, pytest, go test, cargo test or 'make test') and CI will run it."
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then echo "::notice::$msg"; else echo "$msg"; fi
fi
