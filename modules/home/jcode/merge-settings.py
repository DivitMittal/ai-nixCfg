"""Apply a declarative overlay without freezing Jcode's writable config."""

import os
import sys
import tempfile
from collections.abc import Mapping, MutableMapping
from pathlib import Path

import tomlkit


def merge(current, declared):
    for key, value in declared.items():
        old = current.get(key)
        if isinstance(old, MutableMapping) and isinstance(value, Mapping):
            merge(old, value)
        elif key not in current or type(old) is not type(value) or old != value:
            current[key] = value


def sync_table(current, declared):
    for key in list(current.keys()):
        if key not in declared:
            del current[key]
    for key, value in declared.items():
        old = current.get(key)
        if isinstance(old, MutableMapping) and isinstance(value, Mapping):
            sync_table(old, value)
        elif key not in current or type(old) is not type(value) or old != value:
            current[key] = value
            if isinstance(current[key], tomlkit.items.Table) and len(current) == 1:
                current[key].trivia.indent = ""


def set_managed_providers(current, declared):
    # This table is authoritative, not additive: profiles and fields removed
    # from Nix (including models/default_model) must disappear on activation.
    # Credentials live in separate env files, which this script never opens.
    declared_providers = declared.get("providers")
    has_declared = isinstance(declared_providers, Mapping) and bool(declared_providers)
    old = current.get("providers")

    # Mutate in place when possible so tomlkit doesn't stack blank lines after
    # an immediately preceding array-of-tables on every activation.
    if has_declared and isinstance(old, MutableMapping) and old:
        sync_table(old, declared_providers)
        return

    if (
        not has_declared
        and isinstance(old, tomlkit.items.Table)
        and not old
        and not old.is_super_table()
    ):
        return

    current.pop("providers", None)
    ends_with_blank_line = tomlkit.dumps(current).endswith("\n\n")
    current["providers"] = declared_providers if has_declared else tomlkit.table()
    if ends_with_blank_line and isinstance(current["providers"], tomlkit.items.Table):
        current["providers"].trivia.indent = ""


def apply(overlay, target, *, manage_providers=False):
    if target.is_symlink():
        raise ValueError(f"refusing to replace symlink {target}; use a writable file")
    try:
        original = target.read_bytes().decode("utf-8")
    except FileNotFoundError:
        original = ""
    current = tomlkit.parse(original)
    declared = tomlkit.parse(overlay.read_text(encoding="utf-8"))
    if manage_providers:
        set_managed_providers(current, declared)
    merge(current, declared)
    rendered = tomlkit.dumps(current)
    if rendered == original:
        return

    target.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(dir=target.parent, prefix=".config.toml.")
    try:
        mode = target.stat().st_mode & 0o777 if target.exists() else 0o600
        os.fchmod(fd, mode)
        with os.fdopen(fd, "w", encoding="utf-8", newline="") as handle:
            handle.write(rendered)
        os.replace(temporary, target)
    finally:
        Path(temporary).unlink(missing_ok=True)


if __name__ == "__main__":
    try:
        apply(
            Path(sys.argv[1]),
            Path(sys.argv[2]),
            manage_providers="--manage-providers" in sys.argv[3:],
        )
    except (OSError, ValueError, tomlkit.exceptions.TOMLKitError) as exc:
        sys.exit(f"Jcode settings activation failed: {exc}")
