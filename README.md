# tomlcheck-all

Small bash validator for TOML files. It walks each file line by line,
tracks the active table, and prints duplicate keys with their line
numbers. Handy before committing a config change or from a cron job
that checks dotfiles every night.

## Quick start

```sh
git clone https://github.com/oadspit/tomlcheck-all.git
cd tomlcheck-all
./bin/tomlcheck config/*.toml
```

No install step: the entry point sources two files from `lib/` and
only needs bash 4 or newer.

## Options

| flag | meaning |
| --- | --- |
| `-q`, `--quiet` | print failing files only |
| `-s`, `--strict` | treat warnings as failures |
| `-h`, `--help` | print usage |
| `-V`, `--version` | print the version |

## Sample run

Input, `config/app.toml`:

```toml
[server]
port = 8080
port = 9090
```

Output:

```
fail config/app.toml
  error   3: duplicate key 'port' in [server]
checked 1 file(s), 1 with problems
```

## Exit codes

| code | meaning |
| --- | --- |
| 0 | every file parsed, no duplicate keys |
| 1 | at least one file had an error |
| 2 | bad usage or unknown flag |

## How it works

`lib/toml_scan.sh` strips comments, normalizes `[table]` headers and
keeps a key map per table. `lib/report.sh` formats the lines you see
above. `bin/tomlcheck` only handles arguments and the exit status.

## Tests

```sh
./tests/run_tests.sh
```

The runner writes fixtures into a temp directory and checks both the
exit code and the message text.

## Limitations

Values are only checked for balanced quotes. Multi-line strings and
inline tables are passed through without deeper parsing.
