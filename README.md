# SpiceDB Validate GitHub Action

[![Docs](https://img.shields.io/badge/docs-authzed.com-%234B4B6C "Authzed Documentation")](https://docs.authzed.com)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg "Apache 2.0 License")](https://www.apache.org/licenses/LICENSE-2.0.html)
[![Build Status](https://github.com/authzed/action-spicedb-validate/workflows/test/badge.svg "GitHub Actions")](https://github.com/authzed/action-spicedb-validate/actions)
[![Discord Server](https://img.shields.io/discord/844600078504951838?color=7289da&logo=discord "Discord Server")](https://discord.gg/jTysUaxXzM)
[![Twitter](https://img.shields.io/twitter/follow/authzed?color=%23179CF0&logo=twitter&style=flat-square "@authzed on Twitter")](https://twitter.com/authzed)

This project is a [GitHub Action] that runs the [zed] `validate` command for a SpiceDB schema and test data.

A compatible file can be produced by downloading from the [Authzed Playground].

[zed]: https://github.com/authzed/zed
[GitHub Action]: https://github.com/features/actions
[Authzed Playground]: https://play.authzed.com

## Usage

### Single file validation

Add the following to any workflow:

```yaml
steps:
- uses: "actions/checkout@v6"
- uses: "authzed/action-spicedb-validate@v1"
  with:
    validationfile: "myschema.zaml"
```

> **Note:** The `actions/checkout` step is required before running this action.
> Without it, your repository files won't be available and validation will fail with "no such file or directory".

### Multiple files validation

You can validate multiple files using the `validationfiles` input:

```yaml
steps:
- uses: "actions/checkout@v6"
- uses: "authzed/action-spicedb-validate@v1"
  with:
    validationfiles: |
      schemas/schema1.zaml
      schemas/schema2.zaml
```

Comma-separated values are also supported:

```yaml
steps:
- uses: "actions/checkout@v6"
- uses: "authzed/action-spicedb-validate@v1"
  with:
    validationfiles: "schemas/schema1.zaml, schemas/schema2.zaml"
```

You can also use glob patterns (including recursive `**` patterns):

```yaml
steps:
- uses: "actions/checkout@v6"
- uses: "authzed/action-spicedb-validate@v1"
  with:
    validationfiles: "schemas/**/*.zaml"
```

### Inputs

| Input | Description | Required |
|-------|-------------|----------|
| `validationfile` | Path to a validation file. Also accepts whitespace-separated paths or a glob pattern, as in earlier releases | No* |
| `validationfiles` | List of paths to validate (newline or comma separated, supports glob patterns including `**`) | No* |
| `fail-on-warn` | Whether validation warnings should cause the validation to fail | No |

\* At least one of `validationfile` or `validationfiles` must be provided.

The `validationfile`/`validationfiles` paths should be relative to the repository root.

#### `validationfile`

If the value is an existing path it is used as a single file, so paths with spaces work. Otherwise it is split on whitespace and glob-expanded, and all resulting files are passed to a single `zed validate` call whose exit status is the action's. Because of this fallback, a path with spaces that does not exist is treated as several paths. `zed` stops at the first file that fails, so use `validationfiles` to see every failure.

#### `validationfiles`

Entries are separated by newlines or commas. An entry that is an existing path is used as is; otherwise, if it contains `*`, `?` or `[`, it is expanded as a glob pattern (spaces in patterns are preserved). An entry that is a glob pattern matching no files fails the action and names the pattern, even if other entries match. Filenames containing commas are not supported.

Each file is validated with its own `zed validate` call, so every failing file is reported rather than only the first. The action then lists the failing files and exits with the status of the first failing `zed` call.

See [test-schema.zaml] for an example of an input file.

[test-schema.zaml]: test-schema.zaml
