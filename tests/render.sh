#!/usr/bin/env bash
# Render the template for every module_kind and check each rendered repository:
# the emit pipeline produces schemas, check mode is green, and the spec
# validates. Also checks the pre-generation hook refuses bad input.
#
#   tests/render.sh            render + emit + validate
#   SKIP_NPM=1 tests/render.sh render and hook checks only (no registry access)
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
out="${RENDER_DIR:-$here/.render}"
rm -rf "$out"
mkdir -p "$out"

# npm deps come from npmjs only.
export npm_config_userconfig=/dev/null
export npm_config_registry=https://registry.npmjs.org

render() { # kind extra-args...
  local kind="$1"; shift
  cookiecutter --no-input -o "$out/$kind" "$here" module_kind="$kind" "$@" >/dev/null
}

check_kind() { # kind "extra cookiecutter args" expected-schemas...
  local kind="$1" extra="$2"; shift 2
  # shellcheck disable=SC2086
  render "$kind" $extra
  local repo="$out/$kind/spec-objects-example"
  [ -f "$repo/spec_objects_example/manifest.yaml" ] \
    || { echo "FAIL $kind: no manifest" >&2; exit 1; }
  if grep -rIl -e '{{ *cookiecutter' -e '{% *if' -e '{% *for' "$repo" \
      --exclude-dir=node_modules --exclude-dir=.github --exclude=LICENSE; then
    echo "FAIL $kind: unrendered template syntax" >&2; exit 1
  fi
  # A new module releases to the internal npm; npmjs is picked by hand.
  grep -q '^        default: internal$' "$repo/.github/workflows/release-npm.yml" \
    && ! grep -q 'registry.npmjs.org' "$repo/package.json" \
    || { echo "FAIL $kind: releases don't default to the internal npm" >&2; exit 1; }
  if [ "${SKIP_NPM:-}" != 1 ]; then
    (cd "$repo" && npm install --no-audit --no-fund >/dev/null \
      && node scripts/emit-schemas.mjs \
      && node scripts/emit-schemas.mjs --check \
      && node scripts/measure-schema-emission.mjs)
    for schema in "$@"; do
      [ -f "$repo/spec_objects_example/schemas/$schema.json" ] \
        || { echo "FAIL $kind: $schema.json not emitted" >&2; exit 1; }
    done
    if command -v quire >/dev/null; then
      local log
      log="$(mktemp)"
      if ! (cd "$repo" && quire validate --scope . "spec/**/*.md") >"$log" 2>&1; then
        cat "$log" >&2
        if grep -q "paired_run" "$log"; then
          echo "FAIL $kind: the installed engineering-assurance rejects paired_run on" >&2
          echo "  MP-001; it needs a release that includes MeasurementPlan paired_run" >&2
          echo "  (newer than 0.8.1). Update engineering-assurance; the plan is not changed." >&2
        fi
        rm -f "$log"
        exit 1
      fi
      rm -f "$log"
    fi
  fi
  echo "ok $kind"
}

check_kind object "" Element
check_kind artifact "" Note
check_kind mixed "imported_modules=agent-ix/spec-objects-business@0.1.0" Element Note

# a bad value is refused before anything is written
if cookiecutter --no-input -o "$out/bad" "$here" license=MIT >/dev/null 2>&1; then
  echo "FAIL: non-AGPL license was accepted" >&2; exit 1
fi
[ -z "$(find "$out/bad" -type f 2>/dev/null)" ] || { echo "FAIL: refused render wrote files" >&2; exit 1; }
if cookiecutter --no-input -o "$out/bad" "$here" internal_npm_registry=http://npm.example.org >/dev/null 2>&1; then
  echo "FAIL: a registry without https was accepted" >&2; exit 1
fi
echo "ok refusal"

# The private registry is the user's own: absent unless they name one, and no
# organization's address is built in.
if grep -rn 'npm\.pkg\.dev' "$out/object" --exclude-dir=node_modules; then
  echo "FAIL: a rendered module names a registry nobody chose" >&2; exit 1
fi
[ "$(jq 'has("publishConfig")' "$out/object/spec-objects-example/package.json")" = false ]
registry=https://us-west1-npm.pkg.dev/example/packages/
cookiecutter --no-input -o "$out/private" "$here" internal_npm_registry="$registry" >/dev/null
[ "$(jq -r .publishConfig.registry "$out/private/spec-objects-example/package.json")" = "$registry" ]
echo "ok registry"
