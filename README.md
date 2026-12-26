# spinel-check

GitHub Action that installs a [Spinel](https://github.com/matz/spinel) release (cached per OS, architecture, and tag), adds `spinel` and `spin` to `PATH`, and runs your build/test verification command.

## Usage

### Public repository (gem or CLI)

```yaml
name: Spinel

on:
  push:
    branches: [main]
  pull_request:
  schedule:
    - cron: "0 6 * * 1" # catch new Spinel releases weekly
  workflow_dispatch:

jobs:
  spinel:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: shogi-dojo/spinel-check@main
```

Customize the verification command or pin a specific Spinel release:

```yaml
      - id: spinel
        uses: shogi-dojo/spinel-check@main
        with:
          spinel-version: "2026.11.29"
          command: "rake build_native spin_test"
```

Set `command: ""` to only install Spinel and put `spinel` / `spin` on `PATH` for subsequent steps.

### A fork or an unreleased commit

`spinel-ref` builds Spinel from source at a commit (or branch or tag) instead of taking a release:

```yaml
      - uses: shogi-dojo/spinel-check@main
        with:
          spinel-repository: shogi-dojo/spinel
          spinel-ref: 0cc25cc172d0d9f6296f3ea97ae0b4e66f0bb104
```

### A version file

Without `spinel-version` or `spinel-ref`, the action reads one line from `.spinel-version` in `working-directory`:

| Line | Spinel |
| --- | --- |
| `2026.12.22.1` | That `matz/spinel` release |
| `edge` | [`rubyspins/spinel`](https://github.com/rubyspins/spinel/tree/edge) `edge`: the last commit that passed with the Ruby Spins gems |
| `road` | The commit the latest [Spin Road](https://github.com/rubyspins/spin-road) release pins |
| a full commit SHA | That commit of `rubyspins/spinel` |

`checkout: true` builds in a git checkout and exports `SPINEL_ROOT`, `SPINEL_REV`, `SPINEL_REVISION` and `SPINEL_REPOSITORY` to later steps.

### Private repository

Because `shogi-dojo/spinel-check` is a public action and `matz/spinel` releases are public, private repositories can use `shogi-dojo/spinel-check@main` directly with the default `GITHUB_TOKEN` — no personal access token or extra repository settings are required.

```yaml
      - uses: actions/checkout@v7
      - uses: shogi-dojo/spinel-check@main
        with:
          command: "spin build && spin test"
```

## Inputs

| Input | Default | Description |
| --- | --- | --- |
| `spinel-version` | `latest` | `matz/spinel` release tag (e.g. `2026.11.29`) or `latest`. `.spinel-version` wins over `latest`. |
| `spinel-ref` | _(none)_ | Commit, branch or tag to build from source instead of a release. |
| `spinel-repository` | `matz/spinel` | Repository `spinel-ref` is built from. |
| `checkout` | `false` | Build in a git checkout and export its path as `SPINEL_ROOT`. |
| `command` | `spin build && spin test` | Shell command to run after installing Spinel. Empty string installs only. |
| `working-directory` | `.` | Directory in which `command` runs. |
| `token` | `${{ github.token }}` | Token used to look up the release or commit. |

## Outputs

| Output | Description |
| --- | --- |
| `spinel-version` | Resolved release tag, or the commit SHA with `spinel-ref`. |
| `spinel-repository` | Canonical compiler repository URL (`https://github.com/<owner>/<repo>`). |
| `spinel-revision` | Full 40-character commit SHA of the resolved Spinel compiler (also exported as `SPINEL_REPOSITORY` / `SPINEL_REVISION` to `command`). |

## README badge

Add a Shields.io workflow status badge to your gem's `README.md` (replace `<OWNER>`, `<REPO>`, and `spinel.yml` with your workflow filename):

```markdown
[![Spinel-compatible](https://img.shields.io/github/actions/workflow/status/<OWNER>/<REPO>/spinel.yml?branch=main&label=Spinel-compatible)](https://github.com/<OWNER>/<REPO>/actions/workflows/spinel.yml)
```
