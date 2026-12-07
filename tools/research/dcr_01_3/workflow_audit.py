#!/usr/bin/env python3
"""Read-only workflow diagnostics; not a replacement for actionlint or zizmor."""
import argparse
import ast
import hashlib
import json
import re
from pathlib import Path
import sys
import yaml
from yaml.nodes import MappingNode, SequenceNode, ScalarNode

MAX_BYTES = 2 * 1024 * 1024
PIN = re.compile(r"[^@]+@[0-9a-fA-F]{40}\Z")
HERE = re.compile(r"^\s*(?:[A-Za-z_][A-Za-z0-9_]*=[A-Za-z0-9_./:-]+[ \t]+)*(?:[A-Za-z_][A-Za-z0-9_]*=\$\()?(?:python(?:3(?:\.\d+)?)?|\S*/python(?:3(?:\.\d+)?)?)\s+-\s+<<(-?)[ \t]*(['\"])([A-Za-z_][A-Za-z0-9_]*)\2(?:[ \t]+\|[ \t]+tee[ \t]+[A-Za-z0-9_./-]+)?[ \t]*$")
TAINT = re.compile(r"\$\{\{[^}]*github\.(?:event\.(?:issue|pull_request|comment|review|head_commit|discussion)|head_ref|event\.inputs)[^}]*\}\}")


def audit(raw, name="workflow.yml"):
    result = {"path": name, "sha256": hashlib.sha256(raw).hexdigest(),
              "git_blob": hashlib.sha1(b"blob %d\0" % len(raw) + raw).hexdigest(),
              "findings": [], "python_blocks": 0, "python_skipped": 0,
              "external_uses": 0, "yaml_valid": False}
    def finding(code, line, detail):
        result["findings"].append({"code": code, "line": line, "detail": detail})
    if len(raw) > MAX_BYTES:
        finding("LIMIT", 1, "file exceeds size limit")
        return result
    try:
        root = yaml.compose(raw.decode("utf-8"), Loader=yaml.SafeLoader)
    except (UnicodeError, yaml.YAMLError, RecursionError) as exc:
        mark = getattr(exc, "problem_mark", None)
        finding("YAML", mark.line + 1 if mark else 1, str(exc).splitlines()[0])
        return result
    result["yaml_valid"] = isinstance(root, MappingNode)
    if not result["yaml_valid"]:
        finding("YAML_ROOT", 1, "expected mapping")
        return result
    active = set()
    visited_count = 0
    def scan_run(node):
        if not isinstance(node, ScalarNode):
            finding("RUN_TYPE", node.start_mark.line+1, "run must be scalar")
            return
        text = node.value
        if TAINT.search(text):
            finding("TEMPLATE_REVIEW", node.start_mark.line+1, "possible untrusted interpolation; review, not exploit proof")
        lines = text.splitlines()
        i = 0
        while i < len(lines):
            m = HERE.fullmatch(lines[i])
            if not m:
                if re.search(r"\bpython(?:3(?:\.\d+)?)?\s+-\s+<<", lines[i]):
                    result["python_skipped"] += 1
                i += 1
                continue
            start = i
            i += 1
            body = []
            while i < len(lines) and (lines[i].lstrip("\t") if m[1] else lines[i]) != m[3]:
                body.append(lines[i].lstrip("\t") if m[1] else lines[i]); i += 1
            if i == len(lines):
                finding("HEREDOC_UNCLOSED", node.start_mark.line+1, "literal Python heredoc without terminator")
                break
            source = "\n".join(body) + "\n"
            if "${{" in source:
                result["python_skipped"] += 1
            else:
                result["python_blocks"] += 1
                try:
                    ast.parse(source, filename=name)
                    compile(source, name, "exec", dont_inherit=True)
                except (SyntaxError, ValueError, RecursionError) as exc:
                    finding("PYTHON", node.start_mark.line+1, f"block at run offset {start+1}: {exc}")
            i += 1
    def walk(node, path=()):
        nonlocal visited_count
        visited_count += 1
        if visited_count > 100000:
            raise RecursionError("node visit limit")
        if id(node) in active:
            finding("YAML_ALIAS_CYCLE", node.start_mark.line+1, "recursive alias is unsupported")
            return
        active.add(id(node))
        try:
            if isinstance(node, MappingNode):
                keys = set()
                step = (len(path)==4 and path[0]=="jobs" and path[2:]==("steps", "[]")) or path==("runs", "steps", "[]")
                job = len(path)==2 and path[0]=="jobs"
                for key, value in node.value:
                    if not isinstance(key, ScalarNode):
                        finding("COMPLEX_KEY", key.start_mark.line+1, "review non-scalar key")
                        continue
                    k = key.value
                    if k in keys:
                        finding("DUPLICATE_KEY", key.start_mark.line+1, k)
                    keys.add(k)
                    if k == "uses" and isinstance(value, ScalarNode) and (step or job):
                        ref = value.value
                        if not ref.startswith("./") and not ref.startswith("docker://"):
                            result["external_uses"] += 1
                            if not PIN.fullmatch(ref):
                                finding("MUTABLE_REF", value.start_mark.line+1, ref)
                    if k == "run" and step:
                        scan_run(value)
                    walk(value, path+(k,))
            elif isinstance(node, SequenceNode):
                for child in node.value:
                    walk(child, path+("[]",))
        finally:
            active.remove(id(node))
    try:
        walk(root)
    except RecursionError:
        finding("LIMIT", 1, "nesting or alias expansion exceeds analysis limit")
    return result


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("root", type=Path)
    ap.add_argument("--output", type=Path)
    args = ap.parse_args()
    root = args.root.resolve()
    if not root.is_dir():
        ap.error("root is not a directory")
    paths = sorted(p for p in (root/".github/workflows").glob("*") if p.is_file() and p.suffix in (".yml", ".yaml"))
    rows = [audit(p.read_bytes(), str(p.relative_to(root))) for p in paths]
    report = {"files": len(rows), "rows": rows, "limitations": ["Literal Python heredocs only; no execution", "Heuristic injection review; not full schema/security analysis", "No external SHA provenance or Docker digest validation", "Composite actions not scanned by CLI"]}
    data = json.dumps(report, indent=2) + "\n"
    if args.output:
        args.output.write_text(data, encoding="utf-8")
    else:
        print(data, end="")
    return 1 if any(r["findings"] for r in rows) else 0

if __name__ == "__main__":
    sys.exit(main())
