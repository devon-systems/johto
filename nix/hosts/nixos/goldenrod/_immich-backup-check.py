"""Validate the latest Immich database dump before Restic runs and publish its timestamp."""

from __future__ import annotations

import argparse
import gzip
import os
import sys
import tempfile
import time
from pathlib import Path

CHUNK_SIZE = 1024 * 1024
DEFAULT_MAX_AGE_SECONDS = 6 * 3600


def newest_dump(backups_dir: Path) -> Path:
    """Return the newest regular Immich SQL dump in backups_dir."""
    candidates = [
        path
        for path in backups_dir.glob("immich-db-backup-*.sql.gz")
        if path.is_file() and not path.is_symlink()
    ]
    if not candidates:
        raise ValueError(f"No Immich database dumps found in {backups_dir}")
    return max(candidates, key=lambda path: path.stat().st_mtime_ns)


def verify_gzip_integrity(path: Path) -> None:
    """Read the entire gzip stream to confirm CRC and EOF integrity."""
    with gzip.open(path, "rb") as stream:
        while stream.read(CHUNK_SIZE):
            pass


def publish_metric(metric_path: Path, timestamp: int) -> None:
    """Atomically write the dump mtime metric without leaking temp files."""
    descriptor, temporary = tempfile.mkstemp(
        dir=metric_path.parent, prefix=".immich-dump.", suffix=".tmp"
    )
    temp_path = Path(temporary)
    try:
        os.fchmod(descriptor, 0o644)
        with os.fdopen(descriptor, "w", encoding="utf-8") as handle:
            handle.write(
                "# HELP johto_immich_dump_timestamp_seconds UNIX timestamp of the latest validated Immich database dump.\n"
                "# TYPE johto_immich_dump_timestamp_seconds gauge\n"
                f"johto_immich_dump_timestamp_seconds {timestamp}\n"
            )
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temp_path, metric_path)
    finally:
        temp_path.unlink(missing_ok=True)


def check_dump(
    *,
    backups_dir: Path,
    metric_path: Path,
    max_age_seconds: int = DEFAULT_MAX_AGE_SECONDS,
    now: float | None = None,
) -> int:
    """Verify the latest Immich dump is fresh, valid gzip, and stable during verification."""
    dump = newest_dump(backups_dir)
    before = dump.stat()
    timestamp = int(before.st_mtime)
    current_time = int(time.time() if now is None else now)
    age = current_time - timestamp
    if age < 0 or age > max_age_seconds:
        raise ValueError(
            f"Immich database dump {dump.name} is older than {max_age_seconds}s or dated in the future (age={age}s)"
        )

    verify_gzip_integrity(dump)

    after = dump.stat()
    if (before.st_ino, before.st_size, before.st_mtime_ns) != (
        after.st_ino,
        after.st_size,
        after.st_mtime_ns,
    ):
        raise ValueError(
            f"Immich database dump {dump.name} changed during verification"
        )

    try:
        publish_metric(metric_path, timestamp)
    except OSError as err:
        # Metric publishing is best-effort and must not block the backup itself.
        print(
            f"immich-backup-check: failed to write {metric_path}: {err}",
            file=sys.stderr,
        )

    return timestamp


def main(argv: list[str] | None = None) -> int:
    """CLI entrypoint for Restic's Immich backupPrepareCommand."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--backups-dir",
        type=Path,
        default=Path("/mnt/Data/apps/immich/backups"),
    )
    parser.add_argument(
        "--metric-output",
        type=Path,
        default=Path("/var/lib/johto-metrics/immich-dump.prom"),
    )
    parser.add_argument(
        "--max-age-seconds",
        type=int,
        default=DEFAULT_MAX_AGE_SECONDS,
    )
    args = parser.parse_args(argv)
    try:
        check_dump(
            backups_dir=args.backups_dir,
            metric_path=args.metric_output,
            max_age_seconds=args.max_age_seconds,
        )
        return 0
    except (OSError, ValueError, EOFError, gzip.BadGzipFile) as err:
        print(f"immich-backup-check: {err}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
