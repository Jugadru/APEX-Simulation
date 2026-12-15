#!/usr/bin/env python3
"""Read-only validation of regenerated review GLBs; does not grant approval."""
import argparse
import hashlib
import json
from pathlib import Path

LOCK = Path(__file__).with_name("review-lock.json")

def verify(family, workspace):
    lock = json.loads(LOCK.read_text())
    receipt = lock["families"][family]["receipt"]
    if receipt["status"] != "PASS" or receipt["candidate_sha"] != lock["source_sha"]:
        raise ValueError("unqualified receipt")
    root = workspace.resolve(strict=True)
    result = []
    for entry in receipt["levels"]:
        candidate = root / entry["workspace_path"]
        if not candidate.is_file() or candidate.is_symlink() or not candidate.resolve().is_relative_to(root):
            raise ValueError(f"missing or unsafe path: {candidate}")
        if candidate.stat().st_size != entry["bytes"]:
            raise ValueError(f"size mismatch: {candidate}")
        sha = hashlib.sha256(candidate.read_bytes()).hexdigest()
        if sha != entry["sha256"]:
            raise ValueError(f"hash mismatch: {candidate}")
        result.append({"level": entry["level"], "sha256": sha, "path": str(candidate)})
    return {"status": "PASS", "family": family, "files": result,
            "approval": "PENDING_HUMAN_REVIEW", "publication": "BLOCKED"}

if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("family", choices=("2012", "gt", "endurance"))
    p.add_argument("workspace", type=Path)
    a = p.parse_args()
    print(json.dumps(verify(a.family, a.workspace), indent=2))
