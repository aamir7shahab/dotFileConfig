#!/usr/bin/env python3
import configparser
import subprocess
import sys
from pathlib import Path

def parse(text):
    p = configparser.ConfigParser(interpolation=None, delimiters=("=",), strict=True)
    p.optionxform = str
    p.read_string(text)
    return p

path, filename = sys.argv[1:]
raw = Path(filename).read_text()
want = parse(raw)
current = parse(subprocess.check_output(["dconf", "dump", path], text=True))
if all(current.has_section(s) and all(current.get(s,k,fallback=None)==v for k,v in want.items(s)) for s in want.sections()):
    print("unchanged")
else:
    subprocess.run(["dconf", "load", path], input=raw, text=True, check=True)
    print("changed")
