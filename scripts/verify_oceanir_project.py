#!/usr/bin/env python3
"""
Static verification script for OCEANIR iOS.
Checks:
  1. Swift source syntax: delimiter balance, #if/#endif balance, brace balance.
  2. Duplicate top-level type declarations (struct/class/enum/actor/protocol) across targets.
  3. Metal shader syntax sanity.
  4. Info.plist XML validity for Oceanir and OceanirWidgets.
  5. Asset catalog JSON validity & opaque 1024x1024 AppIcon PNG compliance.
  6. JSON validity for apps.json & remote-config.json.
"""

import json
import re
import struct
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def strip_swift_strings_and_comments(code: str) -> str:
    out = []
    i = 0
    n = len(code)
    in_line_comment = False
    block_comment_depth = 0
    in_string = False
    in_multiline_string = False
    raw_hashes = 0

    while i < n:
        ch = code[i]
        nxt = code[i + 1] if i + 1 < n else ""

        if in_line_comment:
            if ch == "\n":
                in_line_comment = False
                out.append("\n")
            i += 1
            continue

        if block_comment_depth > 0:
            if ch == "/" and nxt == "*":
                block_comment_depth += 1
                i += 2
            elif ch == "*" and nxt == "/":
                block_comment_depth -= 1
                i += 2
            else:
                if ch == "\n":
                    out.append("\n")
                i += 1
            continue

        if in_multiline_string:
            if code[i:i + 3] == '"""':
                in_multiline_string = False
                i += 3
            else:
                if ch == "\n":
                    out.append("\n")
                i += 1
            continue

        if in_string:
            if ch == "\\" and raw_hashes == 0:
                if nxt == "(":
                    i += 2
                    depth = 1
                    while i < n and depth > 0:
                        if code[i] == "(":
                            depth += 1
                        elif code[i] == ")":
                            depth -= 1
                        i += 1
                    continue
                i += 2
                continue
            if ch == '"':
                if raw_hashes == 0:
                    in_string = False
                    i += 1
                    continue
                elif code[i + 1:i + 1 + raw_hashes] == "#" * raw_hashes:
                    in_string = False
                    i += 1 + raw_hashes
                    raw_hashes = 0
                    continue
            i += 1
            continue

        if ch == "#":
            j = i
            while j < n and code[j] == "#":
                j += 1
            if j < n and code[j] == '"':
                raw_hashes = j - i
                in_string = True
                i = j + 1
                continue

        if ch == "/" and nxt == "/":
            in_line_comment = True
            i += 2
            continue

        if ch == "/" and nxt == "*":
            block_comment_depth = 1
            i += 2
            continue

        if code[i:i + 3] == '"""':
            in_multiline_string = True
            i += 3
            continue

        if ch == '"':
            in_string = True
            raw_hashes = 0
            i += 1
            continue

        out.append(ch)
        i += 1

    return "".join(out)


def check_swift_file(path: Path) -> tuple[list[str], list[str]]:
    errors = []
    top_types = []
    text = path.read_text(encoding="utf-8")
    cleaned = strip_swift_strings_and_comments(text)

    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    depth = 0
    for line in cleaned.splitlines():
        if depth == 0:
            m = re.match(r"^(?:(?:public|internal|open|final|indirect|@MainActor|@Observable|@objc)\s+)*(?:struct|class|enum|actor|protocol)\s+([A-Za-z_][A-Za-z0-9_]*)", line.strip())
            if m:
                top_types.append(m.group(1))
        for ch in line:
            if ch in "([{":
                stack.append(ch)
                if ch == "{":
                    depth += 1
            elif ch in ")]}":
                if not stack or stack[-1] != pairs[ch]:
                    errors.append(f"{path.relative_to(ROOT)}: unmatched '{ch}'")
                    return errors, top_types
                stack.pop()
                if ch == "}":
                    depth = max(0, depth - 1)
    if stack:
        errors.append(f"{path.relative_to(ROOT)}: unclosed delimiters {stack}")

    if_count = len(re.findall(r"^\s*#if\b", text, flags=re.MULTILINE))
    endif_count = len(re.findall(r"^\s*#endif\b", text, flags=re.MULTILINE))
    if if_count != endif_count:
        errors.append(f"{path.relative_to(ROOT)}: #if ({if_count}) != #endif ({endif_count})")

    return errors, top_types


def check_png_opaque_1024(path: Path) -> list[str]:
    errors = []
    if not path.exists():
        return [f"Missing AppIcon PNG: {path.relative_to(ROOT)}"]
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return [f"{path.relative_to(ROOT)}: not a valid PNG"]
    width, height, bit_depth, color_type = struct.unpack(">IIBB", data[16:26])
    if width != 1024 or height != 1024:
        errors.append(f"{path.relative_to(ROOT)}: expected 1024x1024, got {width}x{height}")
    if color_type not in (2, 0):
        errors.append(f"{path.relative_to(ROOT)}: AppIcon must be opaque RGB (color_type=2), got {color_type}")
    return errors


def main() -> int:
    errors = []
    swift_files = sorted(ROOT.rglob("*.swift"))
    if not swift_files:
        print("ERROR: No Swift files found.")
        return 1

    seen_types: dict[str, dict[str, Path]] = {}
    for sf in swift_files:
        rel = sf.relative_to(ROOT)
        target = rel.parts[0]
        file_errors, top_types = check_swift_file(sf)
        errors.extend(file_errors)
        bucket = seen_types.setdefault(target, {})
        for t in top_types:
            if t in bucket and bucket[t] != rel:
                errors.append(f"Duplicate top-level type '{t}' in {target}: {bucket[t]} and {rel}")
            else:
                bucket[t] = rel

    # Check Metal shaders
    for mf in sorted(ROOT.rglob("*.metal")):
        cleaned = strip_swift_strings_and_comments(mf.read_text(encoding="utf-8"))
        if cleaned.count("{") != cleaned.count("}"):
            errors.append(f"{mf.relative_to(ROOT)}: unbalanced braces in Metal shader")

    # Check Info.plist files
    for plist_rel in ["Oceanir/Info.plist", "OceanirWidgets/Info.plist"]:
        p = ROOT / plist_rel
        if not p.exists():
            errors.append(f"Missing {plist_rel}")
        else:
            try:
                ET.parse(p)
            except ET.ParseError as e:
                errors.append(f"{plist_rel}: invalid XML ({e})")

    # Check Assets JSON & AppIcon
    assets_root = ROOT / "Oceanir/Resources/Assets.xcassets"
    if not assets_root.exists():
        errors.append("Missing Oceanir/Resources/Assets.xcassets")
    else:
        for jf in assets_root.rglob("Contents.json"):
            try:
                json.loads(jf.read_text(encoding="utf-8"))
            except json.JSONDecodeError as e:
                errors.append(f"{jf.relative_to(ROOT)}: invalid JSON ({e})")
        icon_png = assets_root / "AppIcon.appiconset/AppIcon-1024.png"
        errors.extend(check_png_opaque_1024(icon_png))

    # Check JSON config files
    for jrel in ["apps.json", "remote-config.json"]:
        jp = ROOT / jrel
        if not jp.exists():
            errors.append(f"Missing {jrel}")
        else:
            try:
                json.loads(jp.read_text(encoding="utf-8"))
            except json.JSONDecodeError as e:
                errors.append(f"{jrel}: invalid JSON ({e})")

    if not (ROOT / "project.yml").exists():
        errors.append("Missing project.yml")

    print(f"Checked {len(swift_files)} Swift files across {len(seen_types)} targets.")
    if errors:
        print(f"FAILED with {len(errors)} error(s):")
        for err in errors:
            print(f"  - {err}")
        return 1
    print("PASSED: All OCEANIR static integrity checks succeeded with 0 errors!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
