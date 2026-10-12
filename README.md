# setup-quran-pm

[![Test](https://github.com/Itqan-community/setup-quran-pm/actions/workflows/test.yml/badge.svg)](https://github.com/Itqan-community/setup-quran-pm/actions/workflows/test.yml)
[![Release](https://img.shields.io/github/v/release/Itqan-community/setup-quran-pm)](https://github.com/Itqan-community/setup-quran-pm/releases/latest)
[![quran-pm](https://img.shields.io/github/v/release/Itqan-community/quran-pm?label=quran-pm)](https://github.com/Itqan-community/quran-pm)
[![License: MIT](https://img.shields.io/github/license/Itqan-community/setup-quran-pm)](LICENSE)

Install [quran-pm](https://github.com/Itqan-community/quran-pm), the Quran package manager
(formerly itqan-cli), in a GitHub Actions workflow, then install your project's Quranic assets
from [Fanar](https://cms.itqan.dev) with its `quran-assets.yaml` and `quran-assets.lock`.

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: itqan-community/setup-quran-pm@v1
  - run: quran-pm install
```

The action downloads the standalone `quran-pm` binary for the runner from the
[quran-pm releases](https://github.com/Itqan-community/quran-pm/releases), checks it against
the release's `SHA256SUMS`, caches it and puts it on the `PATH` as `quran-pm` and its alias `quran`. It runs on Linux (x64, arm64),
macOS (arm64, x64) and Windows (x64) runners, and needs no Python.

## Inputs

| Input | Default | Description |
|---|---|---|
| `version` | `latest` | The quran-pm version to install, such as `0.10.0`. `latest` is the latest final release. |
| `registry-url` | the public registry | Sets `QURAN_PM_REGISTRY_URL` (and the old `ITQAN_REGISTRY_URL`) for the rest of the job. |
| `install` | `false` | Also run `quran-pm install`. |
| `working-directory` | `.` | Where to run `quran-pm install`: the folder with `quran-assets.yaml`. |
| `api-key` | | An API key for `quran-pm install`. Needed only for assets that require access approval. |
| `cache` | `true` | Cache the binary with `actions/cache`. |

## Outputs

| Output | Description |
|---|---|
| `version` | The installed quran-pm version, such as `0.10.0`. |
| `path` | The path to the `quran-pm` executable. |
| `cache-hit` | Whether the binary came from the cache. |

## Examples

Pin the CLI and install in one step:

```yaml
- uses: itqan-community/setup-quran-pm@v1
  with:
    version: 0.10.0
    install: true
```

Assets that need access approval need the API key of an account that was granted access. Store
it as a repository secret and pass it as `api-key`, or as `QURAN_PM_API_KEY` to the steps that run
`quran-pm`:

```yaml
- uses: itqan-community/setup-quran-pm@v1
- run: quran-pm install
  env:
    QURAN_PM_API_KEY: ${{ secrets.QURAN_PM_API_KEY }}
```

A project in a subfolder:

```yaml
- uses: itqan-community/setup-quran-pm@v1
  with:
    install: true
    working-directory: apps/mobile
```

### Checking dependency update PRs

`quran-pm install` uses the exact versions in `quran-assets.lock`, so running it on a pull request
that bumps an asset version checks that the new version resolves and downloads:

```yaml
name: Assets
on:
  pull_request:
    paths: [quran-assets.yaml, quran-assets.lock]
jobs:
  install:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: itqan-community/setup-quran-pm@v1
        with:
          install: true
          api-key: ${{ secrets.QURAN_PM_API_KEY }}
```

## Renamed from setup-itqan

This action used to be `setup-itqan`, for itqan-cli. Old workflows keep working:
`uses: itqan-community/setup-itqan@v1` redirects here, the `itqan` command is on the `PATH` next
to `quran-pm` (it prints a one-line note about the new name), `ITQAN_API_KEY` and
`ITQAN_REGISTRY_URL` are still read, and versions before 0.10.0 (itqan-cli releases) still
install. Projects that still have `itqan-assets.yaml` / `itqan-assets.lock` keep working too.

## Releasing

Publish a GitHub Release tagged `vX.Y.Z` from `main`. The
[major-tag workflow](.github/workflows/major-tag.yml) then moves `vX` to it, which is what
`@v1` resolves to. Tick *Publish this Action to the GitHub Marketplace* on the release to update
the Marketplace listing.

## License

[MIT](LICENSE)
