# SPDX-License-Identifier: MIT
"""Summarize paired Lua 5.1 logs. Optional third argument is a private text file."""
import csv
import hashlib
import math
import statistics
import sys
from pathlib import Path

log, dest = map(Path, sys.argv[1:3])


def read(file):
    return file.read_text(encoding="utf-8-sig").splitlines()


def records(file, prefix):
    return [s.split("\t") for s in read(log / file) if s.startswith(prefix + "\t")]


def quantile(xs, p):
    return sorted(xs)[math.ceil(len(xs) * p) - 1]


def group(key, rows):
    blocks = [int(x) for r in rows for x in r[-2].split(",")]
    def values(k):
        return [int(r[k]) for r in rows]
    return [*key, len(rows), sum(r[5] == "complete" for r in rows),
            sum(values(6)), sum(values(7)), len(blocks),
            *[quantile(blocks, p) for p in (.5, .95, .99, 1)],
            sum(x > 8 for x in blocks), sum(x >= 16 for x in blocks),
            sum(values(8)), statistics.median(values(8)),
            *[round(statistics.mean(values(i)), 3) for i in range(8, 21)]]


with (dest / "PERFORMANCE.tsv").open("w", newline="") as stream:
    writer = csv.writer(stream, delimiter="\t", lineterminator="\n")
    writer.writerow(("package set catalog distance strategy n complete limited expansions blocks p50 p95 p99 max gt8 ge16 "
                     "activeSum activeMedian activeMean wallMean afterStep journal api projection policy reads timers "
                     "logBytes heapPreKiB heapPeakSample heapGC").split())
    for name, count in (("Measure", 420), ("Focus", 120), ("Cold", 1)):
        a, b = [records(f"{name}-{v}.tsv", "F") for v in "FG"]
        assert len(a) == len(b) == count
        assert all(r[1:8] == s[1:8] and r[15] == s[15] and int(r[7]) <= 1600 for r, s in zip(a, b))
        for v, data in zip("FG", (a, b)):
            summary = group([v, name, "*", "*", "*"], data)
            print(*summary)
            writer.writerow(summary)
            if name == "Measure":
                groups = sorted(set(tuple(r[1:4]) for r in data))
                assert len(groups) == 140
                for item in groups:
                    subset = [r for r in data if tuple(r[1:4]) == item]
                    assert len(subset) == 3
                    writer.writerow(group([v, name, *item], subset))

colors = [records(f"{v}-colors-deDE.log", "COLOR") for v in "FG"]
assert len(colors[0]) == 150 and colors[0] == colors[1]
with (dest / "COLORS.tsv").open("w", newline="") as stream:
    writer = csv.writer(stream, delimiter="\t", lineterminator="\n")
    writer.writerow("version spell role mode simulatedAgreement gate route capital".split())
    for v, cases in zip("FG", colors):
        for row in cases:
            assert row[6] == "/7183" * 7
            writer.writerow([v, *row[1:]])

for lang in ("deDE", "enUS"):
    f, g = [records(f"{v}-replay-{lang}.log", "REPLAY") for v in "FG"]
    assert len(f) == len(g) == 19 and [r[3:] for r in f] == [r[3:] for r in g]
    assert [r[4] for r in g] == ["?"] * 15 + ["20", "20", "?", "?"]
    assert all(r[5:] == ["6", "1"] for r in g)

if len(sys.argv) > 3:
    private = Path(sys.argv[3])
    assert hashlib.sha256(private.read_bytes()).hexdigest() == "f99980c31ccf105ea0de3a69b83aee9ff545c8cb34f5e2fa68c4f593d085fea7"
    lines = read(private)
    q = [x.split(" | ") for x in lines if "[plans] Skill | blocks |" in x]
    c = [x.split("|") for x in lines if "[compact]" in x]
    assert len(c) == 20 and len(q) == 16 and sum(int(x[2]) for x in q) == 65
    assert sum(int(x[1][5:]) for x in c) == 21 and sum(int(x[6][3:]) for x in c) == 111617
    assert all("route=7183" in x and "now=6" in x and "need=1" in x for x in c)
    assert sum("npc_compare | 146 | 20 | 35 | 4 | 127" in x for x in lines) == 2
    assert [r[10] for r in c[1:]] == [r[3] for r in f]
    for i in ("2332", "2334", "2335"):
        a = [x.split(" | ")[4:23] for x in lines if "Skill | color_conflict | " + i + " | " in x]
        assert len(a) == 16 and len(set(map(tuple, a))) == 1
    print("F text verified, compact records, detailed plans, retained peak ms", len(c), len(q), max(float(x[4]) for x in q))
