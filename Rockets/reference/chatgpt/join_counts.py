"""Summarize independently confirmed Minecraft first-pass joins.

Usage
    python3 join_counts.py records.csv
    python3 join_counts.py < records.csv

Input is UTF-8 CSV with exactly these columns, in any order.
    run_id,setup,route,first_pass
    trial-001,broadcast,straight,joined
    trial-002,broadcast,straight,missed
    trial-003,broadcast,straight,unknown

Use a globally unique run_id for each attempted run. setup identifies the
configuration and route identifies its scenario. first_pass must be joined,
missed, or unknown. Record joined only with independent confirmation of the
actual in-game join. A reset alone or an unobserved outcome is unknown.

Output is CSV grouped by setup and route. known_rate_pct uses joined + missed
as its denominator. The all_run bounds assign every unknown to missed or
joined respectively. They describe missing outcomes, not statistical
confidence. Input errors produce no summary and exit with status 2.

Assumptions added for this measurement format
    Each row represents one run and each run has one first-pass outcome.
    setup and route labels describe comparable runs within each group.
    Confirmations are supplied by the player or a verified in-game observer.

Requires Python 3.9 or newer and the standard library only.
"""

import argparse
import csv
import sys
from collections import Counter, defaultdict
from contextlib import nullcontext
from typing import TextIO


def read_counts(source: TextIO) -> dict[tuple[str, str], Counter[str]]:
    """Validate the entire input before returning grouped outcome counts."""
    reader = csv.DictReader(source, strict=True)
    headers = list(reader.fieldnames or [])
    required = {"run_id", "setup", "route", "first_pass"}
    if not headers:
        raise ValueError("missing CSV header")
    # Accept a UTF-8 BOM on stdin as well as when reading a named file.
    headers[0] = headers[0].removeprefix("\ufeff")
    if len(headers) != len(required) or set(headers) != required:
        raise ValueError("CSV header must contain run_id,setup,route,first_pass exactly once")
    reader.fieldnames = headers

    seen: set[str] = set()
    groups: dict[tuple[str, str], Counter[str]] = defaultdict(Counter)
    allowed = {"joined", "missed", "unknown"}
    for row in reader:
        line = reader.line_num
        if None in row or any(value is None for value in row.values()):
            raise ValueError(f"line {line}: wrong number of CSV fields")
        values = {key: value.strip() for key, value in row.items()}
        if any(not value for value in values.values()):
            raise ValueError(f"line {line}: all four fields must be nonempty")
        run_id = values["run_id"]
        if run_id in seen:
            raise ValueError(f"line {line}: duplicate run_id {run_id!r}")
        outcome = values["first_pass"]
        if outcome not in allowed:
            raise ValueError(f"line {line}: first_pass must be joined, missed, or unknown")
        seen.add(run_id)
        groups[(values["setup"], values["route"])][outcome] += 1
    if not seen:
        raise ValueError("CSV contains no run records")
    return dict(groups)


def write_summary(groups: dict[tuple[str, str], Counter[str]], destination: TextIO) -> None:
    """Write deterministic CSV, retaining unknown outcomes explicitly."""
    writer = csv.writer(destination, lineterminator="\n")
    writer.writerow([
        "setup", "route", "joined", "missed", "unknown", "known_runs",
        "total_runs", "known_rate_pct", "all_run_min_pct", "all_run_max_pct",
    ])
    for (setup, route), counts in sorted(groups.items()):
        joined = counts["joined"]
        missed = counts["missed"]
        unknown = counts["unknown"]
        known = joined + missed
        total = known + unknown
        known_rate = f"{100 * joined / known:.2f}" if known else ""
        writer.writerow([
            setup, route, joined, missed, unknown, known, total, known_rate,
            f"{100 * joined / total:.2f}",
            f"{100 * (joined + unknown) / total:.2f}",
        ])


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("csv_file", nargs="?", default="-",
                        help="input CSV path, or - for stdin (default)")
    args = parser.parse_args()
    try:
        with (nullcontext(sys.stdin) if args.csv_file == "-" else
              open(args.csv_file, encoding="utf-8-sig", newline="")) as stream:
            groups = read_counts(stream)
    except (OSError, UnicodeError, csv.Error, ValueError) as error:
        parser.error(str(error))
    write_summary(groups, sys.stdout)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
