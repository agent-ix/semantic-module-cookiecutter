# Adding {{ cookiecutter.repo_name }} to the Quoin catalog

This module is not in the default catalog until somebody puts it there. These are
the steps, so the next person does not have to reconstruct them.

## 1. Publish the package

Tag `vX.Y.Z` and dispatch `.github/workflows/release-npm.yml`. It delegates to
the organization's shared reusable workflow and publishes the package to the
internal npm, under the scope in your organization's `INTERNAL_NPM_SCOPE`
variable. The registry comes from `INTERNAL_NPM_REGISTRY`. Set both to your own
values first. For a public module, pick `npmjs` for that run: it publishes
`@{{ cookiecutter.org }}/{{ cookiecutter.repo_name }}` to the public npm registry
through OIDC Trusted Publishing, and a public version can't be taken back.
{%- if cookiecutter.internal_npm_registry %}

`publishConfig.registry` in `package.json` keeps this module off public npm: a
release to `npmjs` fails while it is there. Remove it to make the module public.
{%- endif %}

**Dry-run first.** Dispatch the workflow with `dry_run` ticked. Then run
`make pack` locally and inspect the tarball: its root must be the module root —
`manifest.yaml` at the top, with `schemas/` and `templates/` beside it — because
that is how a Filament tool discovers a module.

## 2. Add it to the Quoin default catalog

The default catalog is `default-modules.yaml` in `agent-ix/quoin`. Add one entry
there, with the module's git location and the directory that holds its
`manifest.yaml`:

```yaml
  - name: {{ cookiecutter.repo_name }}
    defaultEnabled: true
    source:
      type: git-subdir
      url: {{ cookiecutter.org }}/{{ cookiecutter.repo_name }}
      path: {{ cookiecutter.package_name }}
```

Leave `defaultEnabled` off for a module that should be installable but not
shipped by default.

## 3. Verify the install resolves

From a clean environment:

```bash
quoin module install github:{{ cookiecutter.org }}/{{ cookiecutter.repo_name }}//{{ cookiecutter.package_name }}
quoin catalog list
```

Every type this module exports must appear.

## 4. Add it to the tracking project

Add the repository to the organization's module tracking project (GitHub
Project 18, "Quoin work") so its schema-completion and contract-migration work is
visible beside the rest of the fleet. Give it a `Track` and a board state; a
repository nobody can see on the board is a repository whose drift nobody
notices.
