"""Require identical sporting histories across the two presentation modes."""

import argparse
from itertools import zip_longest
import json
from pathlib import Path


def check(reference: dict, candidate: dict) -> None:
    for field in ("circuit", "seed", "cars", "ticks"):
        if reference[field] != candidate[field]:
            raise ValueError(f"Scenario differs in {field}")
    for run in (reference, candidate):
        if run["status"] != "PASS" or len(run["hashes"]) != run["ticks"]:
            raise ValueError("Incomplete or failed scenario")
    for tick, (expected, actual) in enumerate(
        zip_longest(reference["hashes"], candidate["hashes"]), start=1
    ):
        if expected != actual:
            raise ValueError(f"Sporting history diverged at tick {tick}")
    if reference["sporting_hash"] != candidate["sporting_hash"]:
        raise ValueError("Final sporting hash differs")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", type=Path)
    parser.add_argument("candidate", type=Path)
    paths = parser.parse_args()
    reference = json.loads(paths.reference.read_text(encoding="utf-8"))
    candidate = json.loads(paths.candidate.read_text(encoding="utf-8"))
    check(reference, candidate)
    print(f"PASS {candidate['circuit']} · {candidate['ticks']} ticks · {candidate['sporting_hash']}")


if __name__ == "__main__":
    main()
