#!/usr/bin/env python3
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

LANGUAGES = {
    ".swift": "swift",
    ".js": "js",
    ".cjs": "js",
    ".mjs": "js",
    ".wxss": "css",
    ".wxml": "xml",
    ".html": "xml",
    ".py": "python",
    ".sh": "shell",
    ".yml": "yaml",
    ".yaml": "yaml",
    ".json": "none",
    ".md": "xml",
}

EXCLUDED_PARTS = {".git", ".workbuddy", "__pycache__", "node_modules", "plugins", "docs", "playwright-report", "test-results"}
EXCLUDED_PREFIXES = ("ios/ValenFrench.xcodeproj/", "ios/ValenFrench/Resources/Data.json")
@dataclass(frozen=True)
class Issue:
    path: str
    line: int
    column: int
    rule: str
    message: str
    fixable: bool = False


def relative(path):
    return path.relative_to(ROOT).as_posix()


def display_path(value):
    try:
        return relative(Path(value))
    except ValueError:
        return str(value)


def line_column(text, position):
    line = text.count("\n", 0, position) + 1
    last_newline = text.rfind("\n", 0, position)
    column = position + 1 if last_newline < 0 else position - last_newline
    return line, column


def skip_quoted(text, start, quote, multiline=False):
    index = start + 1
    while index < len(text):
        if text[index] == "\\":
            index += 2
            continue
        if text[index] == quote:
            return index + 1
        if not multiline and text[index] in "\r\n":
            return index
        index += 1
    return len(text)


def skip_triple(text, start, marker):
    index = start + len(marker)
    while index < len(text):
        if text.startswith(marker, index):
            return index + len(marker)
        if text[index] == "\\":
            index += 2
            continue
        index += 1
    return len(text)


def scan_swift(text):
    ranges = []
    index = 0
    while index < len(text):
        if text.startswith('"""', index):
            index = skip_triple(text, index, '"""')
            continue
        if text[index] in ('"', "'"):
            index = skip_quoted(text, index, text[index])
            continue
        if text.startswith("//", index):
            end = text.find("\n", index)
            end = len(text) if end < 0 else end
            ranges.append((index, end))
            index = end
            continue
        if text.startswith("/*", index):
            depth = 1
            end = index + 2
            while end < len(text) and depth:
                if text.startswith("/*", end):
                    depth += 1
                    end += 2
                elif text.startswith("*/", end):
                    depth -= 1
                    end += 2
                else:
                    end += 1
            ranges.append((index, end))
            index = end
            continue
        index += 1
    return ranges


def regex_can_start(text, index):
    cursor = index - 1
    while cursor >= 0 and text[cursor].isspace():
        cursor -= 1
    if cursor < 0:
        return True
    char = text[cursor]
    if char in "([{,;:=!&|?+-*%^~<>":
        return True
    if char == ">" and cursor >= 1 and text[cursor - 1] == "=":
        return True
    start = cursor
    while start >= 0 and (text[start].isalnum() or text[start] == "_"):
        start -= 1
    word = text[start + 1 : cursor + 1]
    return word in {
        "await",
        "case",
        "delete",
        "do",
        "else",
        "in",
        "instanceof",
        "new",
        "of",
        "return",
        "throw",
        "typeof",
        "void",
        "yield",
    }


def skip_regex(text, start):
    index = start + 1
    in_class = False
    while index < len(text):
        char = text[index]
        if char == "\\":
            index += 2
            continue
        if char == "[":
            in_class = True
        elif char == "]":
            in_class = False
        elif char == "/" and not in_class:
            index += 1
            while index < len(text) and text[index].isalnum():
                index += 1
            return index
        elif char in "\r\n":
            return index
        index += 1
    return len(text)


def scan_js(text):
    ranges = []
    index = 0
    while index < len(text):
        char = text[index]
        if char in ('"', "'"):
            index = skip_quoted(text, index, char)
            continue
        if char == "`":
            index = skip_quoted(text, index, char, multiline=True)
            continue
        if char == "/" and index + 1 < len(text):
            following = text[index + 1]
            if following == "/":
                end = text.find("\n", index)
                end = len(text) if end < 0 else end
                ranges.append((index, end))
                index = end
                continue
            if following == "*":
                end = text.find("*/", index + 2)
                end = len(text) if end < 0 else end + 2
                ranges.append((index, end))
                index = end
                continue
            if regex_can_start(text, index):
                index = skip_regex(text, index)
                continue
        index += 1
    return ranges


def scan_css(text):
    ranges = []
    index = 0
    while index < len(text):
        char = text[index]
        if char in ('"', "'"):
            index = skip_quoted(text, index, char)
            continue
        if text.startswith("/*", index):
            end = text.find("*/", index + 2)
            end = len(text) if end < 0 else end + 2
            ranges.append((index, end))
            index = end
            continue
        index += 1
    return ranges


def scan_hash(text, language):
    ranges = []
    index = 0
    while index < len(text):
        if language == "python" and text.startswith(('"""', "'''"), index):
            index = skip_triple(text, index, text[index : index + 3])
            continue
        char = text[index]
        if char in ('"', "'"):
            index = skip_quoted(text, index, char)
            continue
        if char == "#":
            boundary = (
                language == "python"
                or index == 0
                or text[index - 1] in " \t\n=:([{,)"
            )
            if boundary:
                if index == 0 and text.startswith("#!", index):
                    end = text.find("\n", index)
                    index = len(text) if end < 0 else end
                    continue
                end = text.find("\n", index)
                end = len(text) if end < 0 else end
                ranges.append((index, end))
                index = end
                continue
        index += 1
    return ranges


def scan_xml(text):
    ranges = []
    index = text.find("<!--")
    while index >= 0:
        end = text.find("-->", index + 4)
        end = len(text) if end < 0 else end + 3
        ranges.append((index, end))
        index = text.find("<!--", end)
    return ranges


def comment_ranges(text, language):
    if language == "swift":
        return scan_swift(text)
    if language == "js":
        return scan_js(text)
    if language == "css":
        return scan_css(text)
    if language in ("python", "shell", "yaml"):
        return scan_hash(text, language)
    if language == "xml":
        return scan_xml(text)
    return []


def collect_files():
    files = []
    for path in ROOT.rglob("*"):
        if not path.is_file() or path.is_symlink():
            continue
        relative_path = path.relative_to(ROOT)
        if any(part in EXCLUDED_PARTS for part in relative_path.parts):
            continue
        name = relative_path.as_posix()
        if name.startswith(EXCLUDED_PREFIXES):
            continue
        if path.suffix.lower() in LANGUAGES:
            files.append(path)
    return sorted(files)


def comment_issues(path, text, language):
    issues = []
    for start, end in comment_ranges(text, language):
        line, column = line_column(text, start)
        snippet = text[start : min(end, start + 60)].replace("\n", "\\n")
        issues.append(
            Issue(relative(path), line, column, "no-comments", f"remove comment: {snippet}", True)
        )
    return issues


def hygiene_issues(path, text):
    issues = []
    name = relative(path)
    if "\r" in text:
        line, column = line_column(text, text.index("\r"))
        issues.append(Issue(name, line, column, "lf-only", "use LF line endings", True))
    for number, line in enumerate(text.splitlines(), 1):
        stripped = line.rstrip(" \t")
        if stripped != line:
            issues.append(Issue(name, number, len(stripped) + 1, "no-trailing-space", "trailing whitespace", True))
        if "\t" in line:
            issues.append(Issue(name, number, line.index("\t") + 1, "no-tabs", "use spaces instead of tabs"))
    if text and not text.endswith("\n"):
        line, column = line_column(text, len(text))
        issues.append(Issue(name, line, column, "final-newline", "missing final newline", True))
    if text.endswith("\n\n"):
        issues.append(Issue(name, text.count("\n") + 1, 1, "final-newline", "extra blank lines at EOF", True))
    return issues


def syntax_issues(path, text, language):
    issues = []
    name = relative(path)
    if language == "js" and shutil.which("node"):
        result = subprocess.run(
            ["node", "--check", str(path)], cwd=ROOT, capture_output=True, text=True
        )
        if result.returncode:
            detail = result.stderr.strip().splitlines()
            message = detail[-1] if detail else "node --check failed"
            issues.append(Issue(name, 1, 1, "js-syntax", message))
    if language == "python":
        try:
            compile(text, str(path), "exec")
        except SyntaxError as error:
            issues.append(
                Issue(name, error.lineno or 1, error.offset or 1, "python-syntax", error.msg)
            )
    return issues


def swift_resource_dir():
    command = subprocess.run(
        ["xcode-select", "-p"], capture_output=True, text=True, check=False
    )
    if command.returncode:
        return None
    toolchain = Path(command.stdout.strip())
    work = Path(tempfile.gettempdir()) / "valen-lint-swift-root"
    include = work / "usr/include/swift"
    resource = work / "usr/lib/swift"
    if not resource.is_symlink() or not include.is_dir():
        shutil.rmtree(work, ignore_errors=True)
        (work / "usr/lib").mkdir(parents=True)
        include.mkdir(parents=True)
        os.symlink(toolchain / "usr/lib/swift", resource)
        source_include = toolchain / "usr/include"
        for entry in source_include.iterdir():
            if entry.name == "swift":
                continue
            os.symlink(entry, work / "usr/include" / entry.name)
        for entry in (source_include / "swift").iterdir():
            if entry.name != "bridging.modulemap":
                os.symlink(entry, include / entry.name)
    return resource


def swift_typecheck_issues():
    files = sorted(
        path
        for path in collect_files()
        if path.suffix.lower() == ".swift"
        and not relative(path).startswith("ios/Tests/")
    )
    if not files or not shutil.which("xcrun"):
        return []
    resource_dir = swift_resource_dir()
    command = ["xcrun", "swiftc", "-parse-as-library", "-typecheck"]
    if resource_dir:
        command.extend(["-resource-dir", str(resource_dir)])
    command.extend(str(path) for path in files)
    result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True)
    if not result.returncode:
        return []
    issues = []
    for line in result.stderr.strip().splitlines()[:20]:
        match = re.match(r"^(.*?):(\d+):(\d+): error: (.*)$", line)
        if match:
            issues.append(
                Issue(
                    display_path(match.group(1)),
                    int(match.group(2)),
                    int(match.group(3)),
                    "swift-typecheck",
                    match.group(4),
                )
            )
        else:
            issues.append(Issue("swift", 0, 0, "swift-typecheck", line))
    return issues


def normalize_text(text, language, ranges):
    for start, end in sorted(ranges, reverse=True):
        text = text[:start] + text[end:]
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    lines = [line.rstrip(" \t") for line in text.split("\n")]
    while lines and lines[0] == "":
        lines.pop(0)
    while lines and lines[-1] == "":
        lines.pop()
    if not lines:
        return ""
    return "\n".join(lines) + "\n"


def format_issue(issue):
    if issue.line:
        location = f"{issue.path}:{issue.line}:{issue.column}"
    else:
        location = issue.path
    hint = " [fixable]" if issue.fixable else ""
    return f"{location} {issue.rule}: {issue.message}{hint}"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--fix", action="store_true", help="remove comments and normalize whitespace")
    parser.add_argument("--swift", action="store_true", help="also typecheck Swift app sources with xcrun")
    args = parser.parse_args()

    files = collect_files()
    fixed = []
    if args.fix:
        for path in files:
            text = path.read_text(encoding="utf-8")
            language = LANGUAGES[path.suffix.lower()]
            updated = normalize_text(text, language, comment_ranges(text, language))
            if updated != text:
                path.write_text(updated, encoding="utf-8")
                fixed.append(relative(path))
        if fixed:
            print(f"fixed {len(fixed)} files")

    issues = []
    for path in files:
        text = path.read_text(encoding="utf-8")
        language = LANGUAGES[path.suffix.lower()]
        issues.extend(comment_issues(path, text, language))
        issues.extend(hygiene_issues(path, text))
        issues.extend(syntax_issues(path, text, language))
    if args.swift:
        issues.extend(swift_typecheck_issues())

    for issue in sorted(issues, key=lambda item: (item.path, item.line, item.column, item.rule)):
        print(format_issue(issue))
    print(f"lint: {len(issues)} issue(s) across {len(files)} file(s)")
    return 1 if issues else 0


if __name__ == "__main__":
    sys.exit(main())
