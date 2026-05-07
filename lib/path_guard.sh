# shellcheck shell=bash
# Shared helpers for PATH Guard. Source this file from bash scripts.

path_guard_trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

path_guard_config_value() {
  local file="$1" key="$2"
  local line name value
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="$(path_guard_trim "$line")"
    [[ -z "$line" ]] && continue
    [[ "$line" == \[*\] ]] && continue
    [[ "$line" != *=* ]] && continue
    name="$(path_guard_trim "${line%%=*}")"
    value="$(path_guard_trim "${line#*=}")"
    if [[ "$name" == "$key" ]]; then
      value="${value%\"}"
      value="${value#\"}"
      value="${value%\'}"
      value="${value#\'}"
      printf '%s' "$value"
      return 0
    fi
  done < "$file"
  return 1
}

path_guard_load_config() {
  local file="$1" value
  PATH_GUARD_SEPARATOR=":"
  PATH_GUARD_DEDUPE=1
  PATH_GUARD_WARN_MISSING=1
  PATH_GUARD_DROP_MISSING=0
  PATH_GUARD_QUIET=0
  [[ -f "$file" ]] || return 1
  value="$(path_guard_config_value "$file" separator || true)"
  [[ -n "$value" ]] && PATH_GUARD_SEPARATOR="$value"
  value="$(path_guard_config_value "$file" dedupe || true)"
  [[ "$value" == "false" ]] && PATH_GUARD_DEDUPE=0
  value="$(path_guard_config_value "$file" warn_missing || true)"
  [[ "$value" == "false" ]] && PATH_GUARD_WARN_MISSING=0
  value="$(path_guard_config_value "$file" drop_missing || true)"
  [[ "$value" == "true" ]] && PATH_GUARD_DROP_MISSING=1
  value="$(path_guard_config_value "$file" quiet || true)"
  [[ "$value" == "true" ]] && PATH_GUARD_QUIET=1
  return 0
}

path_guard_split_path() {
  local raw="$1" sep="$2" rest item
  PATH_GUARD_ENTRIES=()
  rest="$raw"
  while [[ -n "$rest" ]]; do
    if [[ "$rest" == *"$sep"* ]]; then
      item="${rest%%"$sep"*}"
      rest="${rest#*"$sep"}"
    else
      item="$rest"
      rest=""
    fi
    item="$(path_guard_trim "$item")"
    [[ -z "$item" ]] && continue
    PATH_GUARD_ENTRIES+=("$item")
  done
}

path_guard_clean_path() {
  local raw="$1" sep="$2" dedupe="$3" drop_missing="$4" item
  local -A seen=()
  PATH_GUARD_CLEANED=()
  PATH_GUARD_MISSING=()
  path_guard_split_path "$raw" "$sep"
  for item in "${PATH_GUARD_ENTRIES[@]}"; do
    if [[ ! -d "$item" ]]; then
      PATH_GUARD_MISSING+=("$item")
      if [[ "$drop_missing" == "1" ]]; then
        continue
      fi
    fi
    if [[ "$dedupe" == "1" ]]; then
      if [[ -n "${seen[$item]+x}" ]]; then
        continue
      fi
      seen["$item"]=1
    fi
    PATH_GUARD_CLEANED+=("$item")
  done
}

path_guard_join_path() {
  local sep="$1" out="" item
  shift
  for item in "$@"; do
    if [[ -z "$out" ]]; then
      out="$item"
    else
      out+="$sep$item"
    fi
  done
  printf '%s' "$out"
}
