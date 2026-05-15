#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/path_guard.sh
source "$SCRIPT_DIR/../lib/path_guard.sh"

usage() {
  cat <<'USAGE'
Usage: path_guard.sh [options]

Options:
  --config FILE   Read settings from FILE.
  --check         Exit 1 when PATH has duplicates or missing directories.
  --export        Print an export PATH=... line.
  --quiet         Suppress missing-directory warnings.
  --help          Show this help.
USAGE
}

main() {
  local config="$SCRIPT_DIR/../config/path_guard.toml"
  local check=0 export_mode=0 force_quiet=0
  while (($# > 0)); do
    case "$1" in
      --config)
        if (($# < 2)); then
          echo "path-guard: --config needs a file" >&2
          return 2
        fi
        config="$2"
        shift 2
        ;;
      --check)
        check=1
        shift
        ;;
      --export|--apply)
        export_mode=1
        shift
        ;;
      --quiet)
        force_quiet=1
        shift
        ;;
      --help|-h)
        usage
        return 0
        ;;
      *)
        echo "path-guard: unknown option: $1" >&2
        usage >&2
        return 2
        ;;
    esac
  done

  if ! path_guard_load_config "$config"; then
    echo "path-guard: config not found: $config" >&2
    return 2
  fi
  if ((force_quiet)); then
    PATH_GUARD_QUIET=1
  fi

  local original="${PATH:-}"
  path_guard_clean_path "$original" "$PATH_GUARD_SEPARATOR" "$PATH_GUARD_DEDUPE" "$PATH_GUARD_DROP_MISSING"
  local cleaned
  cleaned="$(path_guard_join_path "$PATH_GUARD_SEPARATOR" "${PATH_GUARD_CLEANED[@]}")"

  if [[ "$PATH_GUARD_WARN_MISSING" == "1" && "$PATH_GUARD_QUIET" == "0" ]]; then
    local missing
    for missing in "${PATH_GUARD_MISSING[@]}"; do
      printf 'path-guard: missing directory: %s\n' "$missing" >&2
    done
  fi

  if ((check)); then
    if [[ "$cleaned" != "$original" ]] || ((${#PATH_GUARD_MISSING[@]} > 0)); then
      return 1
    fi
    return 0
  fi

  if ((export_mode)); then
    local quoted
    printf -v quoted '%q' "$cleaned"
    printf 'export PATH=%s\n' "$quoted"
    return 0
  fi

  printf '%s\n' "$cleaned"
}

main "$@"
