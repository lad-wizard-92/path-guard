# path-guard

PATH Guard keeps shell PATH values readable and predictable. It removes duplicate entries, reports directories that are gone, and can print an export line for a new shell. The entry point is a small profile snippet, so the tool stays out of the way until you call it.

## What it does

- Splits PATH on the configured separator and trims empty items.
- Keeps the first occurrence of each directory when deduplication is on.
- Warns about directories that are not present on disk.
- Drops missing directories when `drop_missing` is enabled.
- Supports plain output, shell export output, and check mode.

## Usage

```sh
./bin/path_guard.sh --config config/path_guard.toml
```

`--export` prints a new `export PATH=...` line. `--check` exits 1 when PATH has duplicates or missing directories. For a profile, review the export before adding `eval "$(./bin/path_guard.sh --export)"`.

## Configuration

```toml
[path_guard]
separator = ":"
dedupe = true
warn_missing = true
drop_missing = false
```

Set `drop_missing = true` to omit missing directories. `quiet = true` suppresses warnings. Unknown keys are ignored so the file can grow later.

## Edge cases

- Empty PATH segments are ignored, matching common shell behaviour.
- Order is preserved after the first occurrence of a directory.
- Missing paths are reported but kept unless `drop_missing` is enabled.

## Troubleshooting

If the export line contains unexpected entries, run `--check` first and inspect the warnings before applying it to a profile.

## Tests

```sh
./tests/run_tests.sh
```
