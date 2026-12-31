#!/usr/bin/env python3
"""Summarize finished, externally retained shared-runner receipts."""
import os
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(os.environ["TEMP"]) / "cfo10w30"

def summarize(case):
    folder = ROOT / case
    exit_code = (folder / "exit.txt").read_text().strip()
    log = (folder / "console.log").read_bytes()
    err = (folder / "stderr.log").read_bytes()
    lines = log.decode(errors="replace").splitlines()
    errors = err.decode(errors="replace").splitlines()
    result = {
        "case": case, "exit": exit_code,
        "completed": any(re.match(r"^(SPLITSTONE REMAINING|VISUAL SAVE)", line) for line in lines),
        "pass_lines": sum(line.startswith("PASS ") for line in lines),
        "failure_lines": [line for line in errors if "ERROR: FAIL " in line or "Parse Error:" in line or "SCRIPT ERROR:" in line],
        "console_sha256": hashlib.sha256(log).hexdigest(),
        "stderr_sha256": hashlib.sha256(err).hexdigest(),
        "summary": [line for line in lines if re.match(r"^(SPLITSTONE (REMAINING|MODEL|MOVEMENT|SOURCE POSE|PERF|CAPTURE|COEXIST)|VISUAL SAVE|ATTACK )", line)],
    }
    for line in lines:
        match = re.match(r"^(SEARCH|IMPACT SEARCH) (splitstone_canyon/\w+) (\w+) (\[.*\])$", line)
        if match:
            kind, key, part, ranks = match.groups()
            result.setdefault("calibration", []).append({"kind": kind, "key": key, "part": part, "best": json.loads(ranks)[0]})
    return result

if __name__ == "__main__":
    print(json.dumps([summarize(case) for case in sys.argv[1:]], indent=2))
