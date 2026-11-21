#!/usr/bin/env python3
"""Builds NARRATION_CLIPS.csv — the recording sheet for ElevenLabs.

Every row is ONE clip to record: its exact file name, the text to say, and
what kind of clip it is. Save each recording as Narration/<file>.m4a (or
.mp3). The app plays recorded clips automatically and falls back to the
system voice for anything not recorded yet, so you can record in batches.

File names MUST match NarrationClips.fileName(for:) in AudioService.swift
(same normalize + FNV-1a rule). Rerun after any content change:

    python3 tools/narration_clips.py
"""
import csv
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "Sources"


def normalize(text: str) -> str:
    out, last_space = [], True
    for ch in text.lower():
        if ("a" <= ch <= "z") or ("0" <= ch <= "9"):
            out.append(ch)
            last_space = False
        elif not last_space:
            out.append(" ")
            last_space = True
    return "".join(out).strip()


def file_name(text: str) -> str:
    norm = normalize(text)
    h = 0x811C9DC5
    for b in norm.encode("utf-8"):
        h ^= b
        h = (h * 0x01000193) & 0xFFFFFFFF
    slug = norm.replace(" ", "_")[:40]
    return f"vo_{slug}_{h:08x}"


clips = {}  # normalized -> (text, kind)


def add(text: str, kind: str):
    text = text.strip()
    if not text or "\\(" in text:
        return
    norm = normalize(text)
    if not norm:
        return
    if norm not in clips:
        clips[norm] = (text, kind)


swift = {p: p.read_text(encoding="utf-8") for p in SRC.rglob("*.swift")}
library = (SRC / "Content" / "ContentLibrary.swift").read_text(encoding="utf-8")
models = (SRC / "Content" / "ContentModels.swift").read_text(encoding="utf-8")

# 1. Whole lines from content.
for key, kind in [("welcomeLine", "world welcome"), ("introLine", "game intro"),
                  ("completionLine", "game complete"), ("prompt", "step prompt"),
                  ("caption", "story step"), ("deliverLine", "game line"),
                  ("decoyLine", "game line")]:
    for m in re.finditer(key + r':\s*"((?:[^"\\]|\\.)*)"', library):
        add(m.group(1), kind)

# 2. Count labels (apostle names etc.).
for m in re.finditer(r"labels:\s*\[(.*?)\]", library, re.S):
    for s in re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1)):
        add(s, "count label")

# 3. World titles + sort-bin titles (spoken inside built lines).
for m in re.finditer(r'(?:BibleWorld|SortCategory)\(\s*id:\s*"[^"]*",\s*title:\s*"([^"]*)"', library):
    add(m.group(1), "name")

# 4. Fixed lines and line pieces in code: speak("..."), say([...]).
for text in swift.values():
    for m in re.finditer(r'\b(?:speak|speakOnce)\(\s*"((?:[^"\\]|\\.)*)"', text):
        add(m.group(1), "game line")
    for m in re.finditer(r"\b(?:say|sayOnce)\(\s*\[(.*?)\]", text, re.S):
        for s in re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1)):
            add(s, "line piece")

# 5. Words: every art name (singular + plural), colors, numbers.
dn = models[models.index("var displayName: String"):models.index("var pluralName: String")]
singular = {}
for m in re.finditer(r"case ([^:]+):\s*return \"([^\"]+)\"", dn):
    for case in re.findall(r"\.(\w+)", m.group(1)):
        singular[case] = m.group(2)
pn = models[models.index("var pluralName: String"):]
pn = pn[:pn.index("default:")]
plural_explicit = {}
for m in re.finditer(r"case ([^:]+):\s*return \"([^\"]+)\"", pn):
    for case in re.findall(r"\.(\w+)", m.group(1)):
        plural_explicit[case] = m.group(2)
for case, word in singular.items():
    add(word, "word")
    add(plural_explicit.get(case, word + "s"), "word")

pal = re.search(r"enum PaletteColor[^{]*\{\s*case ([^\n]+)", models)
for c in re.findall(r"\w+", pal.group(1)):
    add(c.capitalize(), "color")

for n in range(1, 21):
    add(str(n), "number")

order = ["world welcome", "game intro", "game complete", "story step", "step prompt",
         "game line", "line piece", "name", "count label", "word", "color", "number"]
rows = sorted(clips.values(), key=lambda t: (order.index(t[1]), t[0].lower()))

out = ROOT / "NARRATION_CLIPS.csv"
with out.open("w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["file", "text", "kind"])
    for text, kind in rows:
        w.writerow([file_name(text), text, kind])

chars = sum(len(t) for t, _ in rows)
print(f"{len(rows)} clips, {chars} characters -> {out.name}")
