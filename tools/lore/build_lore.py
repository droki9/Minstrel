"""Builds Minstrel's lore files from the plain-text sources in this folder.

Each tools/lore/<Name>.txt becomes Lore<Name>.lua in the addon folder.
Text format (one entry per place, blank lines between entries are fine):

    @Place Name | warcraft.wiki.gg pages used, comma separated
    - A lore card. // A second paragraph of the same card.
    * A "Did you know?" trivia card.
    = Other Place Name          (this other place shows the same cards)

Lines starting with # are comments. Every card is written in our own words
and checked against the sources named on its place's @ line.
Run:  python tools/lore/build_lore.py
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.dirname(os.path.dirname(HERE))


def lua_string(text):
    text = text.replace("\\", "\\\\").replace('"', '\\"')
    return '"' + text + '"'


def parse(path):
    entries, current = [], None
    for n, raw in enumerate(open(path, encoding="utf-8"), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("@"):
            name, _, sources = line[1:].partition("|")
            current = {"name": name.strip(), "sources": sources.strip(), "cards": [], "aliases": []}
            entries.append(current)
        elif current is None:
            sys.exit(f"{path}:{n}: text before the first @place")
        elif line.startswith("="):
            current["aliases"].append(line[1:].strip())
        elif line[0] in "-*":
            text = line[1:].strip().replace(" // ", "\n\n")
            current["cards"].append((line[0] == "*", text))
        else:
            sys.exit(f"{path}:{n}: unknown line: {line[:40]}")
    return entries


def existing_keys():
    keys = set()
    for f in os.listdir(ADDON):
        if f.startswith("Lore") and f.endswith(".lua") and f != "LoreUI.lua":
            for m in re.finditer(r'^\s*(?:L)?\[\s*"([^"]+)"\s*\]\s*=', open(os.path.join(ADDON, f), encoding="utf-8").read(), re.M):
                keys.add((f, m.group(1)))
    return keys


def build(name):
    src = os.path.join(HERE, name + ".txt")
    out_name = "Lore" + name + ".lua"
    entries = parse(src)
    others = {k for f, k in existing_keys() if f != out_name}
    seen = set()
    lines = [
        f"-- Minstrel: lore cards ({name}). Built by tools/lore/build_lore.py from",
        f"-- tools/lore/{name}.txt; edit that file, not this one.",
        "local L = Minstrel_Lore",
        "",
    ]
    for e in entries:
        for key in [e["name"]] + e["aliases"]:
            if key in seen or key in others:
                sys.exit(f"{name}: '{key}' is defined twice")
            seen.add(key)
        if not e["cards"]:
            sys.exit(f"{name}: '{e['name']}' has no cards")
        lines.append(f"-- Sources: {e['sources']}")
        lines.append(f"L[{lua_string(e['name'])}] = {{")
        for trivia, text in e["cards"]:
            t = "trivia = true, " if trivia else ""
            body = lua_string(text).replace("\n", "\\n")
            lines.append("  { " + t + "text = " + body + " },")
        lines.append("}")
        for a in e["aliases"]:
            lines.append(f"L[{lua_string(a)}] = {lua_string(e['name'])}")
        lines.append("")
    open(os.path.join(ADDON, out_name), "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    n = sum(len(e["cards"]) for e in entries)
    print(f"{out_name}: {len(entries)} places, {n} cards")


if __name__ == "__main__":
    for f in sorted(os.listdir(HERE)):
        if f.endswith(".txt"):
            build(f[:-4])
