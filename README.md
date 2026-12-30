# semantic-module-cookiecutter

A [cookiecutter](https://cookiecutter.readthedocs.io/) template for agent-ix
semantic-module repositories: a manifest with a `semantic:` block, a TypeSpec
template, schema emission, spec, tests and a Makefile gate.

```sh
cookiecutter gh:agent-ix/semantic-module-cookiecutter
```

## Variables

| Variable | Meaning |
|---|---|
| `org`, `repo_name`, `package_name` | package identity `<org>/<repo_name>`; `package_name` is the Python package directory |
| `module_kind` | `object`, `artifact` or `mixed` (mixed requires `imported_modules`) |
| `imported_modules` | comma-separated `<org>/<repo>@<x.y.z>` imports (exact versions) |
| `generated_targets` | `semantic.targets`; must include `json-schema` |
| `internal_npm_registry` | your own private npm registry, such as `https://LOCATION-npm.pkg.dev/YOUR-PROJECT/YOUR-REPOSITORY/`. It keeps the module off public npm. Leave it empty for a public module |
| `nav_category_*` | catalog navigation category |
| `license` | `AGPL-3.0-or-later` only |

## What you get

The emit pipeline lives in the rendered repository (`scripts/emit-schemas.mjs`),
not in a package: it wraps `tsp compile`, keeps the module namespace, and
absolutizes relative `$id`/`$ref`. After rendering:

```sh
make bootstrap   # install toolchain, emit schemas
make gate        # validate, lint, schema drift, tests
```

The manifest's `semantic` block follows quoin FR-070: no `semantic_core`; an
optional sibling `import_types` can be added next to `imports`.

## Releases: use your own settings

A rendered module releases through the shared workflow in
[`agent-ix/nodejs-actions`](https://github.com/agent-ix/nodejs-actions#internal-npm-settings).
A release goes to your internal npm unless `npmjs` is picked for that run. Set
these once for your organization, with **your own values**:

| Setting | Kind | Example |
|---|---|---|
| `INTERNAL_NPM_REGISTRY` | Actions variable | `https://LOCATION-npm.pkg.dev/YOUR-PROJECT/YOUR-REPOSITORY/` |
| `INTERNAL_NPM_SCOPE` | Actions variable | `@your-org-internal` |
| `GCP_PYPI_KEY` | Actions secret | your Google service-account key |

With no registry set, an internal release fails and says what to set.

To use the same private registry in every module you render, put
`internal_npm_registry` under `default_context` in your `~/.cookiecutterrc`.

## Testing the template

```sh
make test        # renders every module_kind, emits schemas, validates specs
```

Needs `cookiecutter`, Node 20+ and npm. Dependencies resolve from npmjs.
