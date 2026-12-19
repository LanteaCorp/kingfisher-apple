#!/usr/bin/env python3
# Kingfisher fork: swaps the product name in a built bundle's compiled string
# tables and Info.plist. Run as a post-build phase (see KINGFISHER_CHANGES.md),
# or with --check <bundle> to list values that still contain the old name.
import os
import plistlib
import re
import sys

OLD = "Silo"
BRAND = "Kingfisher"

# String keys whose values are never rewritten.
EXCLUDED_KEYS = {
    "profiles.farm.silo",
}

# Phrases kept verbatim (matched ignoring case).
PROTECTED_PHRASES = [
    "Built on Silo",
    "fork of Silo",
    "based on Silo",
    "Silo Media",
    "upstream Silo",
    "Silo project",
]

INFO_PLIST_BUNDLE_NAMES = {"Silo", "SiloTV"}

_protected = re.compile("|".join(re.escape(p) for p in PROTECTED_PHRASES), re.IGNORECASE)


def residual(text):
    return OLD in _protected.sub("", text)


def rebrand(text):
    parts = []
    last = 0
    for m in _protected.finditer(text):
        parts.append(text[last:m.start()].replace(OLD, BRAND))
        parts.append(m.group(0))
        last = m.end()
    parts.append(text[last:].replace(OLD, BRAND))
    return "".join(parts)


def walk(value, path, found):
    if isinstance(value, str):
        if residual(value):
            found.append((path, value))
        return rebrand(value)
    if isinstance(value, dict):
        return {k: walk(v, path + [k], found) for k, v in value.items()}
    if isinstance(value, list):
        return [walk(v, path + [str(i)], found) for i, v in enumerate(value)]
    return value


def load(path):
    with open(path, "rb") as f:
        data = f.read()
    if data.startswith(b"bplist"):
        return plistlib.loads(data), "binary"
    if data.startswith((b"\xff\xfe", b"\xfe\xff")):
        return plistlib.loads(data.decode("utf-16").encode("utf-8")), "utf-16"
    return plistlib.loads(data), "xml"


def save(path, value, fmt):
    if fmt == "binary":
        data = plistlib.dumps(value, fmt=plistlib.FMT_BINARY, sort_keys=False)
    else:
        data = plistlib.dumps(value, sort_keys=False)
        if fmt == "utf-16":
            data = data.decode("utf-8").encode("utf-16")
    with open(path, "wb") as f:
        f.write(data)


def process_table(path, check, report):
    table, fmt = load(path)
    out = {}
    hits = 0
    for key, value in table.items():
        if key in EXCLUDED_KEYS:
            out[key] = value
            continue
        found = []
        out[key] = walk(value, [key], found)
        hits += len(found)
        report.extend((path, "/".join(p), v) for p, v in found)
    if hits and not check:
        save(path, out, fmt)
    return hits


def process_info_plist(path, check, report):
    info, fmt = load(path)
    hits = 0
    for key, value in info.items():
        if not isinstance(value, str):
            continue
        if key == "CFBundleName" and value in INFO_PLIST_BUNDLE_NAMES:
            info[key] = BRAND
        elif key == "CFBundleDisplayName" or (key.startswith("NS") and key.endswith("UsageDescription")):
            if not residual(value):
                continue
            info[key] = rebrand(value)
        else:
            continue
        hits += 1
        report.append((path, key, value))
    if hits and not check:
        save(path, info, fmt)
    return hits


def process(resources, info_plist, check):
    report = []
    hits = files = 0
    for entry in sorted(os.listdir(resources)):
        lproj = os.path.join(resources, entry)
        if not entry.endswith(".lproj") or not os.path.isdir(lproj):
            continue
        for name in sorted(os.listdir(lproj)):
            if name.endswith((".strings", ".stringsdict")):
                n = process_table(os.path.join(lproj, name), check, report)
                hits += n
                files += bool(n)
    if os.path.isfile(info_plist):
        n = process_info_plist(info_plist, check, report)
        hits += n
        files += bool(n)
    return hits, files, report


def bundle_paths(bundle):
    contents = os.path.join(bundle, "Contents")
    if os.path.isdir(contents):
        return os.path.join(contents, "Resources"), os.path.join(contents, "Info.plist")
    return bundle, os.path.join(bundle, "Info.plist")


def main():
    if sys.argv[1:2] == ["--check"]:
        failed = False
        for bundle in sys.argv[2:]:
            _, _, report = process(*bundle_paths(bundle), check=True)
            for path, key, value in report:
                print(f"{os.path.relpath(path, bundle)}: {key} = {value!r}")
            failed |= bool(report)
        return 1 if failed else 0

    if os.environ.get("KINGFISHER_BRAND_STRINGS", "YES").upper() in ("NO", "0", "FALSE"):
        print("kingfisher-brand-strings: skipped (KINGFISHER_BRAND_STRINGS=NO)")
        return 0
    if sys.argv[1:]:
        resources, info_plist = bundle_paths(sys.argv[1])
    else:
        build_dir = os.environ["TARGET_BUILD_DIR"]
        resources = os.path.join(build_dir, os.environ["UNLOCALIZED_RESOURCES_FOLDER_PATH"])
        info_plist = os.path.join(build_dir, os.environ["INFOPLIST_PATH"])
    hits, files, _ = process(resources, info_plist, check=False)
    print(f"kingfisher-brand-strings: {OLD} -> {BRAND} in {hits} values across {files} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
