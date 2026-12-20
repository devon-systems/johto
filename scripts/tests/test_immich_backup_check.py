"""Unit tests for Goldenrod's Immich backup pre-check."""

import gzip
import importlib.util
import os
import stat
import tempfile
import unittest
from pathlib import Path

MODULE_PATH = (
    Path(__file__).resolve().parents[2]
    / "nix/hosts/nixos/goldenrod/_immich-backup-check.py"
)
spec = importlib.util.spec_from_file_location("immich_backup_check", MODULE_PATH)
assert spec is not None and spec.loader is not None
checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checker)


class ImmichBackupCheckTests(unittest.TestCase):
    def test_valid_fresh_dump_publishes_metric(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            backups = root / "backups"
            metrics = root / "metrics"
            backups.mkdir()
            metrics.mkdir()

            older = backups / "immich-db-backup-20260101.sql.gz"
            newer = backups / "immich-db-backup-20260102.sql.gz"
            older.write_bytes(gzip.compress(b"old"))
            newer.write_bytes(gzip.compress(b"SELECT 1;\n"))
            os.utime(older, (1_700_000_000, 1_700_000_000))
            os.utime(newer, (1_700_010_000, 1_700_010_000))

            metric_file = metrics / "immich-dump.prom"
            timestamp = checker.check_dump(
                backups_dir=backups,
                metric_path=metric_file,
                now=1_700_010_500,
            )
            self.assertEqual(timestamp, 1_700_010_000)
            self.assertEqual(stat.S_IMODE(metric_file.stat().st_mode), 0o644)
            self.assertIn(
                "johto_immich_dump_timestamp_seconds 1700010000\n",
                metric_file.read_text(),
            )
            self.assertEqual([p.name for p in metrics.iterdir()], ["immich-dump.prom"])

    def test_stale_dump_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            dump = root / "immich-db-backup-stale.sql.gz"
            dump.write_bytes(gzip.compress(b"SELECT 1;\n"))
            os.utime(dump, (1_700_000_000, 1_700_000_000))
            with self.assertRaisesRegex(ValueError, "older than"):
                checker.check_dump(
                    backups_dir=root,
                    metric_path=root / "immich-dump.prom",
                    now=1_700_050_000,
                )

    def test_corrupt_gzip_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            dump = root / "immich-db-backup-bad.sql.gz"
            dump.write_bytes(b"not a gzip stream")
            os.utime(dump, (1_700_000_000, 1_700_000_000))
            with self.assertRaises((gzip.BadGzipFile, OSError)):
                checker.check_dump(
                    backups_dir=root,
                    metric_path=root / "immich-dump.prom",
                    now=1_700_000_100,
                )

    def test_unwritable_metric_dir_does_not_fail_backup_or_leak_tmp(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            dump = root / "immich-db-backup-ok.sql.gz"
            dump.write_bytes(gzip.compress(b"SELECT 1;\n"))
            os.utime(dump, (1_700_000_000, 1_700_000_000))
            timestamp = checker.check_dump(
                backups_dir=root,
                metric_path=root / "nonexistent/immich-dump.prom",
                now=1_700_000_100,
            )
            self.assertEqual(timestamp, 1_700_000_000)


if __name__ == "__main__":
    unittest.main()
