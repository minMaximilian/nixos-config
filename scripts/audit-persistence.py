#!/usr/bin/env python3
"""Summarize regular files left outside home bind mounts on a tmpfs root."""

import argparse
from collections import defaultdict
import os
from pathlib import Path
import re
import stat
import sys


def mountpoints():
    # Field five includes same-device binds; decode kernel escapes only once.
    def unescape(match):
        return bytes([int(match[1], 8)])

    with open("/proc/self/mountinfo", "rb") as lines:
        return {
            Path(os.fsdecode(re.sub(rb"\\([0-7]{3})", unescape, line.split(b" ", 5)[4])))
            for line in lines
        }


def audit(home, mounts, include_cache):
    bases = {home}
    for kind, default in (("CONFIG", ".config"), ("DATA", ".local/share"),
                          ("STATE", ".local/state"), ("CACHE", ".cache")):
        bases.add(home / default)
        custom = Path(os.getenv(f"XDG_{kind}_HOME", ""))
        if custom.is_absolute():
            bases.add(custom)
            if kind == "CACHE" and not include_cache:
                mounts = mounts | {custom}

    totals = defaultdict(lambda: [0, 0])
    unreadable = 0
    pending = [(home, Path("."))]
    while pending:
        directory, group = pending.pop()
        if directory in mounts:
            continue
        try:
            with os.scandir(directory) as entries:
                for entry in entries:
                    path = Path(entry.path)
                    if path in mounts:
                        continue
                    try:
                        info = entry.stat(follow_symlinks=False)
                    except OSError:
                        unreadable += 1
                        continue
                    if stat.S_ISDIR(info.st_mode):
                        if not include_cache and entry.name.lower() in {
                            ".cache", "cache", "code cache", "gpucache", "__pycache__"
                        }:
                            continue
                        child = group
                        if directory in bases or path in bases:
                            child = path.relative_to(home)
                        pending.append((path, child))
                    elif stat.S_ISREG(info.st_mode):
                        totals[group][0] += 1
                        totals[group][1] += info.st_size
        except OSError:
            unreadable += 1

    print("files\tbytes\tgroup")
    for group, (count, size) in sorted(totals.items()):
        print(count, size, ascii(str(group)), sep="\t")
    if unreadable:
        print(f"Partial scan: {unreadable} unreadable directories or entries", file=sys.stderr)
    return int(bool(unreadable))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--home", type=Path, default=Path.home())
    parser.add_argument("--include-cache", action="store_true")
    args = parser.parse_args(argv)
    try:
        mounts = mountpoints()
    except (OSError, IndexError, ValueError):
        parser.error("cannot read /proc/self/mountinfo; scan cancelled")
    if not mounts:
        parser.error("empty mount table; scan cancelled")
    if args.home.is_symlink() or not args.home.is_dir():
        parser.error("home must be a directory, not a symlink")
    return audit(args.home.resolve(), mounts, args.include_cache)


if __name__ == "__main__":
    sys.exit(main())
