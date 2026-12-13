"""Find visible files under the home directory by name."""

from collections import deque
import json
import os
from pathlib import Path
import sys


def find_files(home, query, limit=8):
    terms = query.casefold().split()
    if not terms:
        return []

    directories = deque([home])
    matches = []
    while directories:
        try:
            with os.scandir(directories.popleft()) as entries:
                for entry in entries:
                    if entry.name.startswith(".") or entry.name in ("node_modules", "__pycache__"):
                        continue
                    try:
                        if entry.is_dir(follow_symlinks=False):
                            directories.append(entry.path)
                        elif all(term in entry.name.casefold() for term in terms) and entry.is_file():
                            matches.append(entry.path)
                            if len(matches) == limit:
                                return matches
                    except OSError:
                        continue
        except OSError:
            continue
    return matches


if __name__ == "__main__":
    print(json.dumps(find_files(Path.home(), sys.argv[1])))
