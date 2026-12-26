#!/usr/bin/env python3
"""Checks that the String Catalogs and the Swift code agree. Needs no Xcode.

Fails on: a string in code with no catalog entry, a catalog entry no code uses, English values whose
placeholders don't match the key, and UI text that skips the catalog.
"""
import json
import pathlib
import re
import sys

APP = pathlib.Path(__file__).resolve().parent.parent / "App"

# Places where a string literal becomes a catalog key.
MARKERS = [r"String\(localized:\s*", r"LocalizedStringResource\(\s*", r"LocalizedStringResource\s*=\s*",
           r"IntentDescription\(\s*", r"@Parameter\(title:\s*", r"shortTitle:\s*"]

# Places where a bare literal would reach the screen without being a catalog key.
UNLOCALIZED = re.compile(
    r'(?:\b(?:Text|Button|Label|Toggle|TextField|DatePicker|Stepper|ShareLink|Section|Picker|NavigationLink)\(\s*'
    r'|\.(?:navigationTitle|page|confirmationDialog|accessibilityLabel|accessibilityHint|alert)\(\s*'
    r'|\bBadge\(text:\s*)"')

SPECIFIER = re.compile(r"%(?:\d+\$)?(lld|@)|%#@(\w+)@")


def literal(source, start):
    """Reads the Swift literal at `start`. Each interpolation becomes a NUL character."""
    assert source[start] == '"'
    out, i = [], start + 1
    while source[i] != '"':
        if source.startswith("\\(", i):
            depth, i = 1, i + 2
            while depth:
                if source[i] == '"':
                    i += 1
                    while source[i] != '"':
                        i += 2 if source[i] == "\\" else 1
                depth += {"(": 1, ")": -1}.get(source[i], 0)
                i += 1
            out.append("\0")
        elif source[i] == "\\":
            out.append({"n": "\n", "t": "\t"}.get(source[i + 1], source[i + 1]))
            i += 2
        else:
            out.append(source[i])
            i += 1
    return "".join(out)


def keys_in_code():
    found = {}
    for path in sorted(APP.glob("*.swift")):
        source = path.read_text()
        for marker in MARKERS:
            for match in re.finditer(marker, source):
                if source[match.end():match.end() + 1] == '"':
                    found.setdefault(literal(source, match.end()), path.name)
    return found


def pattern(key):
    return "".join("%(?:lld|@)" if c == "\0" else re.escape(c) for c in key)


def english_values(entry):
    """Every English string of an entry, with plural substitutions written back as %lld."""
    en = entry["localizations"]["en"]
    if "variations" in en:
        return [v["stringUnit"]["value"] for v in en["variations"]["plural"].values()]
    value = en["stringUnit"]["value"]
    for name, sub in en.get("substitutions", {}).items():
        assert set(sub["variations"]["plural"]) >= {"one", "other"}, f"substitution {name} needs one and other"
        value = value.replace(f"%#@{name}@", f"%{sub['argNum']}${sub['formatSpecifier']}")
    return [value]


def main():
    errors = []
    catalog = json.loads((APP / "Localizable.xcstrings").read_text())
    assert catalog["sourceLanguage"] == "en"
    code = keys_in_code()
    used = set()
    for key, where in code.items():
        matches = [k for k in catalog["strings"] if re.fullmatch(pattern(key), k)]
        if len(matches) != 1:
            shown = key.replace("\0", "\\(…)")
            errors.append(f"{where}: {len(matches)} catalog entries for “{shown}”")
        used.update(matches)
    errors += [f"catalog: no code uses “{k}”" for k in catalog["strings"] if k not in used]

    for key, entry in catalog["strings"].items():
        wanted = sorted(m.group(1) for m in SPECIFIER.finditer(key))
        for value in english_values(entry):
            if sorted(m.group(1) for m in SPECIFIER.finditer(value)) != wanted:
                errors.append(f"catalog: placeholders of “{value}” don't match “{key}”")
        plural = entry["localizations"]["en"].get("variations", {}).get("plural")
        if plural is not None and set(plural) < {"one", "other"}:
            errors.append(f"catalog: “{key}” needs one and other")

    for path in sorted(APP.glob("*.swift")):
        for number, line in enumerate(path.read_text().splitlines(), 1):
            if UNLOCALIZED.search(line):
                errors.append(f"{path.name}:{number}: text skips the catalog: {line.strip()}")

    shortcuts = json.loads((APP / "AppShortcuts.xcstrings").read_text())["strings"]
    phrases = set()
    for block in re.findall(r"phrases:\s*\[(.*?)\]", (APP / "Shortcuts.swift").read_text()):
        for match in re.finditer('"', block):
            text = block[match.start():].split('"')[1]
            if text:
                phrases.add(text.replace("\\(.applicationName)", "${applicationName}").replace("\\(\\.$dish)", "${dish}"))
                break
    if phrases != set(shortcuts):
        errors.append(f"AppShortcuts.xcstrings has {sorted(shortcuts)}, code has {sorted(phrases)}")

    print("\n".join(errors) if errors else f"Strings OK: {len(catalog['strings'])} keys, {len(phrases)} shortcut phrases.")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
