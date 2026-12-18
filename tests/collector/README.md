# Cases of the collector

The check `collector` runs [`tests/collector.sh`](../collector.sh), which runs the commands `collect` and `freshness` on each case of this directory, with the clock stopped at the time of the case and the stand-in [`tests/gh.sh`](../gh.sh) in place of `gh`.

## Files of a case

Each case is a directory whose name says what it shows, with these files:

- `after/` holds the records that the commands must leave, byte for byte.
- `answers/` holds the answers of the API.
- `before/` holds the records on which the commands run, which are empty without the directory.
- `<command>.stderr` holds the error output that the command `<command>` must write, which is empty without the file.
- `outcomes` holds one line per command to run, in their order: its name and the status that it must exit with.
- `README.md` says what the case shows, and how its answers were trimmed or edited from those of the API.
- `requests` holds one line per request that `gh` may receive: its endpoint, then the files of `answers/` that give its answer, one per page.
- `time` holds the date-time in UTC at which the commands run.
