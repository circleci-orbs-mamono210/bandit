#!/bin/bash
set -eo pipefail

BLACK_ARGS=()
EXTRA_ARGS=()
TARGETS=()

is_true() {
  case "${1,,}" in
    true | 1 | yes | on)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

validate_exit_zero_preflight() {
  local -a PREFLIGHT_ARGS=()
  local PREFLIGHT_STATUS=0
  local i=0

  if ! is_true "${PARAM_EXIT_ZERO}"; then
    return 0
  fi

  # Preserve the same explicit config and required-version settings used by
  # the real Black invocation. When no config file is specified, Black's
  # normal pyproject.toml discovery still applies.
  if [ -n "${PARAM_CONFIG_FILE}" ]; then
    PREFLIGHT_ARGS+=('--config' "${PARAM_CONFIG_FILE}")
  fi

  if [ -n "${PARAM_REQUIRED_VERSION}" ]; then
    PREFLIGHT_ARGS+=('--required-version' "${PARAM_REQUIRED_VERSION}")
  fi

  # extra-args is intended for Black options not exposed directly by the Orb,
  # but preserve --config and --required-version here as well so that an
  # equivalent preflight is performed if either is supplied through it.
  for ((i = 0; i < ${#EXTRA_ARGS[@]}; i++)); do
    case "${EXTRA_ARGS[$i]}" in
      --config | --required-version)
        if ((i + 1 < ${#EXTRA_ARGS[@]})); then
          PREFLIGHT_ARGS+=(
            "${EXTRA_ARGS[$i]}"
            "${EXTRA_ARGS[$((i + 1))]}"
          )
          i=$((i + 1))
        fi
        ;;
      --config=* | --required-version=*)
        PREFLIGHT_ARGS+=("${EXTRA_ARGS[$i]}")
        ;;
      *)
        ;;
    esac
  done

  echo 'Validating black configuration before applying exit-zero.'

  set +e
  black "${PREFLIGHT_ARGS[@]}" --code 'pass' >/dev/null
  PREFLIGHT_STATUS=$?
  set -e

  if [ "${PREFLIGHT_STATUS}" -ne 0 ]; then
    echo \
      'black preflight failed; exit-zero does not mask configuration or required-version errors.' \
      >&2
    exit "${PREFLIGHT_STATUS}"
  fi
}

if is_true "${PARAM_CHECK}"; then
  BLACK_ARGS+=('--check')
fi

if is_true "${PARAM_DIFF}"; then
  BLACK_ARGS+=('--diff')
fi

case "${PARAM_COLOR}" in
  always)
    BLACK_ARGS+=('--color')
    ;;
  never)
    BLACK_ARGS+=('--no-color')
    ;;
  *)
    ;;
esac

if [ -n "${PARAM_CONFIG_FILE}" ]; then
  BLACK_ARGS+=('--config' "${PARAM_CONFIG_FILE}")
fi

if [ -n "${PARAM_LINE_LENGTH}" ]; then
  BLACK_ARGS+=('--line-length' "${PARAM_LINE_LENGTH}")
fi

if [ -n "${PARAM_TARGET_VERSIONS}" ]; then
  IFS=', ' read -r -a TARGET_VERSIONS <<< "${PARAM_TARGET_VERSIONS}"
  for TARGET_VERSION in "${TARGET_VERSIONS[@]}"; do
    if [ -n "${TARGET_VERSION}" ]; then
      BLACK_ARGS+=('--target-version' "${TARGET_VERSION}")
    fi
  done
fi

if [ -n "${PARAM_REQUIRED_VERSION}" ]; then
  BLACK_ARGS+=('--required-version' "${PARAM_REQUIRED_VERSION}")
fi

if [ -n "${PARAM_INCLUDED_PATHS}" ]; then
  BLACK_ARGS+=('--include' "${PARAM_INCLUDED_PATHS}")
fi

if [ -n "${PARAM_EXCLUDED_PATHS}" ]; then
  BLACK_ARGS+=('--exclude' "${PARAM_EXCLUDED_PATHS}")
fi

if [ -n "${PARAM_EXTEND_EXCLUDED_PATHS}" ]; then
  BLACK_ARGS+=('--extend-exclude' "${PARAM_EXTEND_EXCLUDED_PATHS}")
fi

if [ -n "${PARAM_FORCE_EXCLUDED_PATHS}" ]; then
  BLACK_ARGS+=('--force-exclude' "${PARAM_FORCE_EXCLUDED_PATHS}")
fi

if is_true "${PARAM_SKIP_STRING_NORMALIZATION}"; then
  BLACK_ARGS+=('--skip-string-normalization')
fi

if is_true "${PARAM_SKIP_MAGIC_TRAILING_COMMA}"; then
  BLACK_ARGS+=('--skip-magic-trailing-comma')
fi

if is_true "${PARAM_PREVIEW}"; then
  BLACK_ARGS+=('--preview')
fi

if is_true "${PARAM_FAST}"; then
  BLACK_ARGS+=('--fast')
fi

if is_true "${PARAM_NO_CACHE}"; then
  BLACK_ARGS+=('--no-cache')
fi

if [ -n "${PARAM_WORKERS}" ]; then
  BLACK_ARGS+=('--workers' "${PARAM_WORKERS}")
fi

if is_true "${PARAM_VERBOSE}"; then
  BLACK_ARGS+=('--verbose')
fi

# Split extra-args on shell whitespace without evaluating shell syntax or
# performing pathname expansion.
if [ -n "${PARAM_EXTRA_ARGS}" ]; then
  read -r -a EXTRA_ARGS <<< "${PARAM_EXTRA_ARGS}"
  BLACK_ARGS+=("${EXTRA_ARGS[@]}")
fi

# Split targets on shell whitespace without performing pathname expansion.
# Paths containing whitespace are not supported by this parameter format.
read -r -a TARGETS <<< "${PARAM_TARGETS}"

printf 'PARAM_CHECK=%q\n' "${PARAM_CHECK}"
printf 'PARAM_DIFF=%q\n' "${PARAM_DIFF}"
printf 'PARAM_EXIT_ZERO=%q\n' "${PARAM_EXIT_ZERO}"
printf 'Command:'
printf ' %q' black "${BLACK_ARGS[@]}" "${TARGETS[@]}"
printf '\n'

# Black also uses exit code 1 for a required-version mismatch. When exit-zero
# is enabled, perform a separate validation first so that such an error cannot
# be mistaken for the --check "would reformat" status.
validate_exit_zero_preflight

STATUS=0

if [ -n "${PARAM_OUTPUT_FILE}" ]; then
  mkdir -p "$(dirname "${PARAM_OUTPUT_FILE}")"
  set +e
  black "${BLACK_ARGS[@]}" "${TARGETS[@]}" 2>&1 | tee "${PARAM_OUTPUT_FILE}"
  STATUS="${PIPESTATUS[0]}"
  set -e
else
  set +e
  black "${BLACK_ARGS[@]}" "${TARGETS[@]}"
  STATUS=$?
  set -e
fi

# At this point the required-version/configuration preflight has already
# succeeded. Exit code 1 from the formatting run can therefore be treated as
# the --check "would reformat" result when exit-zero is enabled.
if [ "${STATUS}" -eq 1 ] && is_true "${PARAM_EXIT_ZERO}"; then
  echo 'black reported files that would be reformatted, exit-zero is set.'
  exit 0
fi

exit "${STATUS}"
