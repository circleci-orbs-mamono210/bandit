# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-08-07

Initial stable release of the Black CircleCI Orb.

### Added

* Added the `black/install` command for installing Black with `pip`.
* Added the `black/execute` command for running Black against Python source files.
* Added the configurable `black/default` Python executor.
* Added CI-oriented defaults using `black --check --diff`.
* Added support for explicit Black configuration files with `config-file`.
* Added support for `required-version` validation.
* Added configurable line length with `line-length`.
* Added support for multiple Python target versions with `target-versions`.
* Added include and exclusion controls with `included-paths`, `excluded-paths`, `extend-excluded-paths` and `force-excluded-paths`.
* Added style controls for string normalization, magic trailing commas, preview mode and fast mode.
* Added configurable Black worker count.
* Added support for disabling the Black cache.
* Added configurable colour output for CircleCI logs and artifacts.
* Added `output-file` support for saving Black output as a CircleCI artifact.
* Added `exit-zero` support for report-generation steps that should not fail when files require formatting.
* Added `extra-args` for Black command-line options that are not exposed directly by the Orb.
* Added support for installing Black extras such as `jupyter`.
* Added examples for checking, formatting, installation and artifact reporting.
* Added integration tests covering commands, parameters, installation and executor resource classes.
* Added Orb linting, packing, review and ShellCheck to the development pipeline.
* Added production publishing from Semantic Versioning tags.

### Changed

* `targets` and `extra-args` are parsed as whitespace-separated Bash arrays without pathname expansion.
* Documented the limitations of whitespace-separated `targets` and `extra-args`.
* Documented Black exit codes used by the Orb, including command-line and configuration errors.
* Documented the interaction between `exit-zero` and `required-version`.

### Fixed

* Prevented `exit-zero` from masking a `required-version` mismatch.
* Added a Black configuration and version preflight before applying `exit-zero`.
* Prevented unintended Bash pathname expansion when parsing `targets`.
* Prevented unintended Bash pathname expansion when parsing `extra-args`.

[Unreleased]: https://github.com/circleci-orbs-mamono210/black/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/circleci-orbs-mamono210/black/releases/tag/v1.0.0
