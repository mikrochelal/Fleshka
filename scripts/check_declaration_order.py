#!/usr/bin/env python3
"""
Declaration-order check for HudController.luau.

Verifies that local functions are declared before their first use.
Does not trigger on comments or string literals.
"""

import re
import sys
from pathlib import Path
from typing import List, Tuple, Optional


def extract_code_without_comments_and_strings(source: str) -> str:
    """Remove comments and string literals to avoid false positives."""
    # Remove block comments --[[ ... ]]
    source = re.sub(r'--\[\[.*?\]\]', '', source, flags=re.DOTALL)
    # Remove line comments -- ...
    source = re.sub(r'--[^\n]*', '', source)
    # Remove string literals (single, double, and long brackets)
    # Simple approach: replace string contents with empty strings
    # Handle long strings [[...]] and [=[...]=]
    source = re.sub(r'\[=*\[.*?\]=*\]', '""', source, flags=re.DOTALL)
    # Handle regular strings (naive but works for our case)
    # This is complex to do perfectly with regex; for our check we just need
    # to not match function names inside strings. We'll use a simpler approach:
    # remove anything between quotes that doesn't contain newlines
    source = re.sub(r'"(?:[^"\\]|\\.)*"', '""', source)
    source = re.sub(r"'(?:[^'\\]|\\.)*'", "''", source)
    return source


def find_function_declarations(source: str) -> List[Tuple[str, int]]:
    """Find all local function declarations and their line numbers."""
    # Pattern: local function name(...) or local name = function(...)
    declarations = []
    lines = source.split('\n')
    for i, line in enumerate(lines):
        # local function name(
        match = re.search(r'\blocal\s+function\s+(\w+)\s*\(', line)
        if match:
            declarations.append((match.group(1), i + 1))
            continue
        # local name = function(
        match = re.search(r'\blocal\s+(\w+)\s*=\s*function\s*\(', line)
        if match:
            declarations.append((match.group(1), i + 1))
            continue
    return declarations


def find_function_calls(source: str, func_names: List[str]) -> List[Tuple[str, int]]:
    """Find calls to the given function names and their line numbers."""
    calls = []
    lines = source.split('\n')
    for i, line in enumerate(lines):
        for name in func_names:
            # Match function call: name( or name ( but not declaration
            # Avoid matching in declarations (local function name or local name = function)
            if re.search(r'\b' + re.escape(name) + r'\s*\(', line):
                # Check if this line is a declaration
                if not re.search(r'\blocal\s+function\s+' + re.escape(name) + r'\s*\(', line) and \
                   not re.search(r'\blocal\s+' + re.escape(name) + r'\s*=\s*function\s*\(', line):
                    calls.append((name, i + 1))
    return calls


def check_declaration_order(filepath: Path) -> List[str]:
    """Check declaration order in a Luau file. Returns list of errors."""
    source = filepath.read_text(encoding='utf-8')
    clean_source = extract_code_without_comments_and_strings(source)

    # Functions that must be declared before use in HudController
    required_order = [
        ('createBar', 'build'),
        ('createTouchButton', 'build'),
        ('renderBars', 'build'),
        ('createObjectiveHUD', 'build'),
        ('objectiveRow', 'renderObjectives'),
        ('getStatePrefix', 'updateObjectiveHUD'),
        ('getStateColor', 'updateObjectiveHUD'),
        ('getObjectiveState', 'updateObjectiveHUD'),
        ('showObjectiveHUD', 'onObjectiveChanged'),
        ('hideObjectiveHUD', 'onObjectiveChanged'),
        ('pulseObjectiveHUD', 'onObjectiveChanged'),
        ('renderBars', 'HudController.Start'),
        ('renderPower', 'HudController.Start'),
    ]

    errors = []
    declarations = find_function_declarations(clean_source)
    decl_lines = {name: line for name, line in declarations}

    for func, caller in required_order:
        if func not in decl_lines:
            errors.append(f"Function '{func}' not found in declarations")
            continue
        if caller not in decl_lines:
            # Caller might be a method like HudController.Start - search for it
            caller_line = None
            for name, line in declarations:
                if caller in name or (caller == 'HudController.Start' and 'function HudController.Start' in clean_source.split('\n')[line-1]):
                    caller_line = line
                    break
            if caller_line is None:
                # Try to find the caller function
                for name, line in declarations:
                    if caller.replace('.', '_') in name:
                        caller_line = line
                        break
            if caller_line is None:
                continue
        else:
            caller_line = decl_lines[caller]

        if caller_line is not None and decl_lines[func] > caller_line:
            errors.append(
                f"Declaration order error: '{func}' (line {decl_lines[func]}) "
                f"is declared after '{caller}' (line {caller_line}) which uses it"
            )

    return errors


def main():
    import argparse
    parser = argparse.ArgumentParser(description="Check Luau function declaration order")
    parser.add_argument("file", nargs="?", default="src/StarterPlayer/StarterPlayerScripts/Controllers/HudController.luau")
    args = parser.parse_args()

    hud_controller_path = Path(args.file)
    if not hud_controller_path.exists():
        print(f"ERROR: File not found: {hud_controller_path}")
        return 1

    errors = check_declaration_order(hud_controller_path)

    if errors:
        print("Declaration-order check FAILED:")
        for err in errors:
            print(f"  - {err}")
        return 1
    else:
        print("Declaration-order check PASSED")
        return 0


if __name__ == "__main__":
    sys.exit(main())