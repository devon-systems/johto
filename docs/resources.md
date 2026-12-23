# Weekly resource review

Olivine writes the latest seven-day report to
`/var/lib/johto-resource-report/weekly.tsv` each Monday at 09:00 Eastern.
Run the same read-only queries from a tailnet machine with:

```sh
python3 nix/hosts/nixos/olivine/observability/_resource-report.py olivine
```

Compare the first full week after reconciliation with the December 23 baseline
of about 257 container restarts, including 227 for Plex and seven for Nextcloud
cron. Aim for fewer than 25 total and fewer than two for Plex. Kernel OOM counts
include individual processes killed together. Check pod termination reasons
before attributing restarts to memory pressure.

The report samples the busiest replica every five minutes, grouped by workload
and container across rollouts. Memory is in MiB. Requests are current. A dash
means no measurement. Investigate RSS above the request at p95 and check p99,
working set, restarts and node pressure before lowering any request. Short
spikes such as cron runs can fall between samples. Review changes in Git.

## Plex recovery

The init container changes explicit automatic loudness analysis preferences
to `never` before Plex starts. This affects the entire library. Existing media
and analysis results stay in place. Check the 01:00–07:00 Eastern maintenance
window for new OOM kills. If they persist, correlate the last transcoder job
with kernel logs before changing limits.

To restore analysis after investigating item 27338, remove the preference edit
and its init container config mount in Git. Once Flux has rolled out that change,
restore the previous Library setting in Plex (scheduled and when media is added).
Removing the init code alone leaves the persisted preference disabled.
