#!/bin/bash
set -eo pipefail

BLACK_ARGS=()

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

# Word splitting is intended here because extra-args may contain several flags.
# shellcheck disable=SC2206
if [ -n "${PARAM_EXTRA_ARGS}" ]; then
  BLACK_ARGS+=(${PARAM_EXTRA_ARGS})
fi

# Word splitting is intended here because targets may contain several paths.
# shellcheck disable=SC2206
TARGETS=(${PARAM_TARGETS})

printf 'PARAM_CHECK=%q\n' "${PARAM_CHECK}"
printf 'PARAM_DIFF=%q\n' "${PARAM_DIFF}"
printf 'PARAM_EXIT_ZERO=%q\n' "${PARAM_EXIT_ZERO}"
printf 'Command:'
printf ' %q' black "${BLACK_ARGS[@]}" "${TARGETS[@]}"
printf '\n'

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

# Exit code 1 means black would reformat something. Anything else, in
# particular 123, is an internal error and must keep failing the step even
# when exit-zero is set.
if [ "${STATUS}" -eq 1 ] && is_true "${PARAM_EXIT_ZERO}"; then
  echo 'black reported files that would be reformatted, exit-zero is set.'
  exit 0
fi

exit "${STATUS}"
