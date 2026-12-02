"""Research-only year-specific SVG reference extraction; no game data edits.

F1DB / upstream circuit outline creators, CC BY 4.0. Adaptation: sample
SVG centre stroke and uniformly scale the polyline to declared courseLength.
SVG is not surveyed geometry; unknown width, elevation, orientation and timing.
"""
import argparse
import bisect
import hashlib
import json
import math
from pathlib import Path
from xml.etree import ElementTree as ET
from svgpathtools import parse_path

SAMPLES = 1024
NS = "{http://www.w3.org/2000/svg}"

def verified_bytes(path, expected):
    data = path.read_bytes()
    digest = hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()
    if digest != expected:
        raise ValueError(f"{path}: blob mismatch")
    return data

def outline(svg, declared):
    root = ET.fromstring(svg)
    if root.tag != NS + "svg" or any("transform" in x.attrib for x in root.iter()):
        raise ValueError("unsupported SVG coordinate transform")
    paths = list(root.iter(NS + "path"))
    if len(paths) != 1:
        raise ValueError("expected a single circuit stroke")
    path = parse_path(paths[0].attrib["d"])
    if not len(path) or not path.iscontinuous() or not path.isclosed():
        raise ValueError("nonclosed or disconnected SVG")
    dense = [path[0].start]
    for seg in path:
        length = seg.length()
        if not math.isfinite(length) or length < 0:
            raise ValueError("invalid segment length")
        if length <= 1e-10:
            continue
        # Dense parametric approximation followed by arc-length resampling.
        n = max(8, math.ceil(length / 0.15))
        for i in range(1, n + 1):
            p = seg.point(i / n)
            if not (math.isfinite(p.real) and math.isfinite(p.imag)):
                raise ValueError("invalid coordinate")
            if abs(p - dense[-1]) > 1e-9:
                dense.append(p)
    if abs(dense[-1] - dense[0]) > 1e-7:
        raise ValueError("path not closed")
    dense[-1] = dense[0]
    distances = [0.0]
    for a, b in zip(dense, dense[1:]):
        distances.append(distances[-1] + abs(b-a))
    length = distances[-1]
    if length <= 0:
        raise ValueError("degenerate path")
    points = []
    for i in range(SAMPLES):
        s = i * length / SAMPLES
        j = bisect.bisect_right(distances, s)-1
        u = (s-distances[j])/(distances[j+1]-distances[j])
        points.append(dense[j]+(dense[j+1]-dense[j])*u)
    closed_length = sum(abs(points[(i+1)%SAMPLES]-p) for i,p in enumerate(points))
    if closed_length <= 0:
        raise ValueError("degenerate resampled path")
    scale = declared/closed_length
    origin = points[0]
    # Keep SVG y-down and sample order: no inferred race direction or timing.
    points = [[(p.real-origin.real)*scale, (p.imag-origin.imag)*scale] for p in points]
    return points, length, scale

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--directory", type=Path, required=True)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--season", type=Path, required=True)
    args = parser.parse_args()
    source = json.loads(args.manifest.read_text())["historical_outline_reference"]
    tracks = json.loads(args.season.read_text())["tracks"]
    if [r["code"] for r in source["tracks"]] != [t["code"] for t in tracks] or len(tracks)!=20:
        raise ValueError("historical calendar mismatch")
    output = []
    for row, track in zip(source["tracks"], tracks):
        code = row["code"]
        raw = verified_bytes(args.directory / (code+".race.yml"),row["race_sha"]).decode()
        meta = dict(line.split(": ",1) for line in raw.splitlines() if ": " in line)
        if (meta["circuitLayoutId"] != row["layout"] or
            int(meta["round"]) != int(row["round"].split("-")[0]) or
            not meta["date"].startswith("2012-") or
            abs(float(meta["courseLength"])*1000-row["declared_m"])>1e-6 or
            abs(float(track["lap_km"])*1000-row["declared_m"])>1e-6 or
            int(meta["turns"]) != row["turns"] or meta["direction"] != row["direction"]):
            raise ValueError(f"{code}: historical race metadata mismatch")
        svg = verified_bytes(args.directory / (code+".svg"),row["svg_sha"])
        points, raw_length, scale = outline(svg,row["declared_m"])
        output.append({"code":code,"layout":row["layout"],"declared_m":row["declared_m"],
                       "turns":row["turns"],"official_direction_metadata":row["direction"],
                       "points_m":points,"raw_svg_length":raw_length,"scale":scale,
                       "source":source["source"],"commit":source["commit"],"license":source["license"],
                       "quality":source["quality"],"width_status":"unknown",
                       "direction_verified":False,"timing_line_verified":False,
                       "historical_layout_verified":False,"sporting_ready":False})
    (args.directory/"historical_outlines.json").write_text(json.dumps(output,allow_nan=False))
    print("METRIC_HISTORICAL_OUTLINE_EXTRACTION_PASS",len(output))

if __name__ == "__main__":
    main()
