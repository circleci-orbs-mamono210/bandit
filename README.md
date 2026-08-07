# Black Orb

[![CircleCI Build Status](https://circleci.com/gh/circleci-orbs-mamono210/black.svg?style=shield)](https://circleci.com/gh/circleci-orbs-mamono210/black)
[![CircleCI Orb Version](https://badges.circleci.com/orbs/orbss/black.svg)](https://circleci.com/orbs/registry/orb/orbss/black)
[![GitHub License](https://img.shields.io/badge/license-MIT-lightgrey.svg)](https://github.com/circleci-orbs-mamono210/black/blob/main/LICENSE)

A CircleCI Orb for running [Black](https://black.readthedocs.io/), the uncompromising Python code formatter.

This Orb provides:

* A command for installing Black with `pip`
* A command for executing Black
* A configurable Python executor
* Check mode and diff output by default, so the job fails on unformatted code
* Line length, target version and style options
* Include, exclude, extend-exclude and force-exclude patterns
* Diff capture to a file for storage as a build artifact
* Support for `pyproject.toml` and other Black configuration files

## Orb Registry

The published Orb, parameter reference and generated examples are available in the CircleCI Orb Registry:

https://circleci.com/developer/orbs/orb/orbss/black

## Quick Start

The default executor uses a CircleCI Python convenience image. Black is not preinstalled, so run `black/install` before `black/execute`.

```yaml
version: 2.1

orbs:
  black: orbss/black@1.0.0

jobs:
  execute-black:
    executor: black/default
    steps:
      - checkout
      - black/install
      - black/execute

workflows:
  black:
    jobs:
      - execute-black
```

By default, Black checks the current working directory recursively and prints a diff of the changes it would make. The job fails when any file is not formatted. Nothing is written back to the checkout.

## Check Mode Is the Default

Black's own default is to rewrite files in place. That is not useful inside a CI container, where the reformatted checkout is discarded at the end of the job, so this Orb defaults `check` and `diff` to `true`:

| Parameters                    | Black invocation         | Behaviour                                          |
| ----------------------------- | ------------------------ | -------------------------------------------------- |
| defaults                      | `black --check --diff .` | Fails on unformatted code, prints the diff         |
| `diff: false`                 | `black --check .`        | Fails on unformatted code, prints only the summary |
| `check: false`                | `black --diff .`         | Always succeeds, prints the diff                   |
| `check: false`, `diff: false` | `black .`                | Rewrites the files, always succeeds                |

`--diff` on its own never fails a job. Keep `check: true` whenever the job is meant to act as a gate.

## Using an Existing Executor

The commands can be used with an existing Docker executor. Run `black/install` when the selected image does not already provide Black.

```yaml
version: 2.1

orbs:
  black: orbss/black@1.0.0

jobs:
  execute-black:
    docker:
      - image: cimg/python:3.13
    steps:
      - checkout
      - black/install:
          version: "26.5.1"
      - black/execute:
          targets: src

workflows:
  black:
    jobs:
      - execute-black
```

Pinning the Black version is strongly recommended. Black's stable style changes once a year, and an unpinned install can turn a green pipeline red without any change to the repository. `required-version` can be used as a second guard:

```yaml
- black/execute:
    required-version: "26"
```

A `required-version` mismatch always fails the step, including when `exit-zero: true` is enabled.

## Configuration with pyproject.toml

Black reads `[tool.black]` from `pyproject.toml` automatically, without any extra install extras.

```toml
[tool.black]
line-length = 100
skip-string-normalization = true
extend-exclude = "/(migrations|_generated)/"
```

The Orb only passes a flag when the parameter differs from Black's own default, so settings in the configuration file are preserved unless the Orb parameter explicitly overrides them.

Use `config-file` to point at a different file:

```yaml
- black/execute:
    config-file: build/black.toml
```

Black also supports `required-version` in its configuration. When `exit-zero` is enabled, the Orb performs a small preflight before the formatting run so a required-version mismatch or configuration error cannot be mistaken for the `--check` "would reformat" status.

## Formatting Selected Paths

Use `targets` to select files or directories.

```yaml
- black/execute:
    targets: src tests scripts
```

`targets` is parsed as a whitespace-separated list. Each resulting item is passed to Black as a separate argument.

The Orb does not ask Bash to perform pathname expansion while parsing this parameter. Characters such as `*`, `?` and `[]` are therefore preserved and passed literally to Black rather than being expanded according to files in the CircleCI checkout.

For example:

```yaml
- black/execute:
    targets: src tests
```

is passed as two arguments:

```text
src
tests
```

Because the parameter is whitespace-separated, paths containing whitespace are not currently supported.

For example, the following does not represent a single path:

```yaml
- black/execute:
    targets: "tests/my source"
```

Supporting paths containing whitespace would require a different parameter representation and is outside the current interface.

## Excluding Paths

Black's exclusion options take **regular expressions**, not comma-separated path lists.

`extend-excluded-paths` adds to Black's built-in exclusions, which already cover `.git`, `.venv`, `build`, `dist` and similar directories.

```yaml
- black/execute:
    extend-excluded-paths: '/(migrations|vendor)/'
```

`excluded-paths` replaces the built-in list entirely, so use it only when that is intended.

`force-excluded-paths` also applies to paths passed explicitly as targets, which is what makes it useful when the target list is generated from changed files.

```yaml
- black/execute:
    force-excluded-paths: '\.pyi$'
```

Black also skips everything listed in `.gitignore` by default.

## Line Length and Target Versions

```yaml
- black/execute:
    line-length: "100"
    target-versions: py311 py312
```

`target-versions` accepts a space or comma separated list and is passed to Black once per entry. Leaving it empty lets Black infer the versions from the project metadata.

## Style Options

```yaml
- black/execute:
    skip-magic-trailing-comma: true
    skip-string-normalization: true
```

`preview: true` enables the style changes scheduled for the next major release.

Options not exposed directly by the Orb can be passed with `extra-args`:

```yaml
- black/execute:
    extra-args: --unstable
```

Multiple arguments can be supplied as a whitespace-separated string:

```yaml
- black/execute:
    extra-args: --workers 2 --verbose
```

The Orb splits `extra-args` on whitespace and passes each item to Black as a separate argument.

Bash pathname expansion is not performed during this parsing. Values containing `*`, `?` or `[]` are therefore not expanded according to files in the CircleCI checkout.

`extra-args` is not evaluated as a shell command line. Shell quoting syntax inside the parameter is not reinterpreted.

For example:

```yaml
- black/execute:
    extra-args: '--include "foo bar"'
```

does not guarantee that `"foo bar"` is passed as one argument. Arguments that require embedded whitespace should instead use a dedicated Orb parameter where one is available.

## Formatting Jupyter Notebooks

Notebook support requires the `jupyter` extra.

```yaml
- black/install:
    extras: jupyter
    version: "26.5.1"
- black/execute:
    targets: notebooks
```

Black picks up `.ipynb` files during recursive searches on its own. `extra-args: --ipynb` is only needed to force notebook parsing for files with a different extension.

## Saving the Diff as an Artifact

Use `output-file` to tee Black's combined output into a file. The parent directory is created automatically.

```yaml
version: 2.1

orbs:
  black: orbss/black@1.0.0

jobs:
  execute-black:
    executor: black/default
    steps:
      - checkout
      - black/install

      - black/execute:
          color: never
          exit-zero: true
          output-file: reports/black.diff

      - store_artifacts:
          path: reports

      - black/execute:

workflows:
  black:
    jobs:
      - execute-black
```

`exit-zero: true` prevents the reporting step from stopping the job when unformatted files are found, so the artifact is stored. The second run is the one that decides whether the job passes.

Before an `exit-zero` formatting run, the Orb validates Black's configuration and `required-version` with an already formatted code snippet. If that preflight fails, the step fails immediately. `exit-zero` therefore does not hide a Black version mismatch.

`color: never` keeps ANSI escape sequences out of the file. Use `color: always` on the gating run instead, so the diff is coloured in the CircleCI log, which renders ANSI but is not a TTY.

## Exit Codes

Black commonly returns the following exit codes when used by this Orb:

| Code | Meaning                                                                 |
| ---- | ----------------------------------------------------------------------- |
| 0    | Nothing would change                                                    |
| 1    | Some files would be reformatted, or the required version does not match |
| 2    | Command-line usage or configuration error                               |
| 123  | Internal Black error                                                    |

For a normal `--check` run, Black documents `0`, `1` and `123` as the primary result codes. Exit code `2` can also be returned when Black cannot process its command-line arguments or configuration, for example when an explicitly specified configuration file cannot be found.

When `exit-zero` is enabled, the Orb performs a configuration and version preflight before the actual formatting run. A `required-version` mismatch therefore remains a failure even though Black reports it with exit code `1`.

After the preflight succeeds, `exit-zero` masks exit code `1` from the formatting run when files would be reformatted. Command-line and configuration errors such as exit code `2`, and internal errors such as exit code `123`, continue to fail the step.

## Commands

### `black/install`

Installs Black using `pip`.

| Parameter | Type   | Default | Description                                                 |
| --------- | ------ | ------- | ----------------------------------------------------------- |
| `extras`  | string | `""`    | Comma-separated pip extras, such as `jupyter`               |
| `version` | string | `""`    | Black version to install; empty installs the latest release |

### `black/execute`

Runs Black against the selected source files or directories.

| Parameter                   | Type    | Default | Description                                                                                         |
| --------------------------- | ------- | ------- | --------------------------------------------------------------------------------------------------- |
| `check`                     | boolean | `true`  | Return the status instead of writing files back                                                     |
| `color`                     | enum    | `auto`  | Colour the diff: `auto`, `always` or `never`                                                        |
| `config-file`               | string  | `""`    | Configuration file to read options from                                                             |
| `diff`                      | boolean | `true`  | Print a diff of the changes Black would make                                                        |
| `excluded-paths`            | string  | `""`    | Exclusion regex, replaces the built-in list                                                         |
| `exit-zero`                 | boolean | `false` | Exit successfully when files would be reformatted; version/configuration errors still fail          |
| `extend-excluded-paths`     | string  | `""`    | Exclusion regex, added to the built-in list                                                         |
| `extra-args`                | string  | `""`    | Whitespace-separated additional Black arguments; shell quoting and glob expansion are not evaluated |
| `fast`                      | boolean | `false` | Skip the AST equivalence check                                                                      |
| `force-excluded-paths`      | string  | `""`    | Exclusion regex applied to explicit targets too                                                     |
| `included-paths`            | string  | `""`    | Inclusion regex, overrides every exclusion                                                          |
| `line-length`               | string  | `""`    | Characters allowed per line                                                                         |
| `no-cache`                  | boolean | `false` | Skip reading and writing Black's cache                                                              |
| `output-file`               | string  | `""`    | Path to tee the combined output into                                                                |
| `preview`                   | boolean | `false` | Enable the next major release's style changes                                                       |
| `required-version`          | string  | `""`    | Fail unless Black reports this version; never masked by `exit-zero`                                 |
| `skip-magic-trailing-comma` | boolean | `false` | Ignore trailing commas as a splitting hint                                                          |
| `skip-string-normalization` | boolean | `false` | Leave string quotes and prefixes alone                                                              |
| `target-versions`           | string  | `""`    | Space or comma separated Python versions                                                            |
| `targets`                   | string  | `.`     | Whitespace-separated files or directories; shell glob expansion is not performed                    |
| `verbose`                   | boolean | `false` | Report unchanged and skipped files                                                                  |
| `workers`                   | string  | `""`    | Number of parallel worker processes                                                                 |

## Executor

### `black/default`

A configurable CircleCI Python executor for running Black.

Black is not preinstalled. Run `black/install` before `black/execute`.

| Parameter        | Type   | Default            | Description                       |
| ---------------- | ------ | ------------------ | --------------------------------- |
| `image`          | string | `cimg/python:3.14` | Docker image used by the executor |
| `resource_class` | enum   | `small`            | CircleCI resource class           |

Supported resource classes are `small`, `medium`, `medium+` and `large`.

```yaml
executor:
  name: black/default
  image: cimg/python:3.13
  resource_class: medium
```

Black defaults to one worker per CPU. On a `small` resource class, set `workers` explicitly if the formatting run becomes unstable.

## Changelog

Release history and notable changes are recorded in [CHANGELOG.md](CHANGELOG.md).

## Development

The Orb source is stored under `src/` in unpacked Orb format.

The CircleCI pipeline performs:

* Orb linting
* Orb packing
* Orb review
* ShellCheck
* Integration tests
* Production publishing from semantic version tags

The Orb slug has to exist in the registry before the first publish:

```text
circleci orb create orbss/black --no-prompt
```

Production releases use Semantic Versioning tags:

```text
v1.0.0
```

The `v1.0.0` tag publishes Orb version `1.0.0`.

## License

This project is released under the [MIT License](https://github.com/circleci-orbs-mamono210/black/blob/main/LICENSE).

