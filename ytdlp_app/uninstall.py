"""Find and remove easy-dlp's own files (never the user's downloads).

Everything is moved to the Trash rather than deleted, so an uninstall can be
undone from Finder. A development checkout (a folder with ``.git``) keeps its
source code; only the generated environment folders are removed.
"""

from __future__ import annotations

import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Callable

from .runtime import project_root as _default_project_root
from .settings import _config_dir, _legacy_config_dir

APP_BUNDLE_NAME = "easy-dlp.app"
DESKTOP_ALIAS_NAME = "easy-dlp"


@dataclass(frozen=True)
class UninstallItem:
    label: str
    path: Path
    is_data: bool = False


@dataclass(frozen=True)
class UninstallPlan:
    items: list[UninstallItem]
    notes: list[str]
    dev_checkout: bool


def _same(a: Path, b: Path) -> bool:
    try:
        return a.resolve() == b.resolve()
    except OSError:
        return False


def _is_safe_target(path: Path, home: Path) -> bool:
    """Refuse anything that could be a broad, shared location."""
    try:
        resolved = path.resolve()
    except OSError:
        return False
    if len(resolved.parts) < 3:
        return False
    protected = {Path("/").resolve(), home.resolve()}
    protected |= {(home / name).resolve() for name in (
        "Desktop", "Documents", "Downloads", "Music", "Movies", "Pictures",
        "Applications", "Library", "Library/Application Support",
    )}
    return resolved not in protected


def _looks_like_install(root: Path) -> bool:
    return (root / "run.sh").is_file() and (root / "ytdlp_app").is_dir()


def _installed_app_points_here(app: Path, root: Path) -> bool:
    marker = app / "Contents" / "Resources" / "project_root"
    try:
        target = Path(marker.read_text(encoding="utf-8").strip())
    except OSError:
        return False
    return _same(target, root)


def _desktop_alias_points_here(alias: Path, root: Path) -> bool:
    """Finder alias files are bookmark data that embeds the target's path."""
    if not alias.is_file() or alias.is_symlink():
        return alias.is_symlink() and _same(alias.resolve().parent, root)
    try:
        data = alias.read_bytes()[:65536]
    except OSError:
        return False
    return data.startswith(b"book") and root.name.encode() in data and APP_BUNDLE_NAME.encode() in data


def plan_uninstall(
    *,
    include_data: bool,
    project_root: Path | None = None,
    home: Path | None = None,
    data_dirs: list[Path] | None = None,
) -> UninstallPlan:
    root = Path(project_root or _default_project_root())
    home = Path(home or Path.home())
    if data_dirs is None:
        data_dirs = [_config_dir(), _legacy_config_dir()]

    items: list[UninstallItem] = []
    notes: list[str] = []
    dev_checkout = (root / ".git").exists()

    if dev_checkout:
        for name, label in ((".venv", "Python packages"), (".tools", "Python, ffmpeg and setup tools")):
            if (root / name).exists():
                items.append(UninstallItem(label, root / name))
        notes.append("This is a development checkout, so its source code is kept.")
    elif _looks_like_install(root):
        items.append(UninstallItem("easy-dlp program files", root))
    else:
        notes.append(f"Program folder not recognized, left in place: {root}")

    installed_app = home / "Applications" / APP_BUNDLE_NAME
    if installed_app.is_dir() and _installed_app_points_here(installed_app, root):
        items.append(UninstallItem("Applications shortcut", installed_app))

    alias = home / "Desktop" / DESKTOP_ALIAS_NAME
    if (alias.exists() or alias.is_symlink()) and _desktop_alias_points_here(alias, root):
        items.append(UninstallItem("Desktop shortcut", alias))

    if include_data:
        for index, d in enumerate(data_dirs):
            if d.exists():
                label = "Settings, saved cookies and history" if index == 0 else "Settings from an older version"
                items.append(UninstallItem(label, d, is_data=True))

    safe = [i for i in items if _is_safe_target(i.path, home)]
    for skipped in (i for i in items if i not in safe):
        notes.append(f"Skipped unsafe location: {skipped.path}")
    return UninstallPlan(safe, notes, dev_checkout)


def _macos_trash(path: Path) -> None:
    from Foundation import NSFileManager, NSURL  # type: ignore[import-not-found]

    ok, _result, error = NSFileManager.defaultManager().trashItemAtURL_resultingItemURL_error_(
        NSURL.fileURLWithPath_(str(path)), None, None,
    )
    if not ok:
        raise OSError(str(error.localizedDescription()) if error else "could not move to Trash")


def default_trash() -> Callable[[Path], None] | None:
    """The platform's move-to-Trash function, or None if unsupported."""
    if sys.platform != "darwin":
        return None
    try:
        import Foundation  # type: ignore[import-not-found]  # noqa: F401
    except ImportError:
        return None
    return _macos_trash


def run_uninstall(plan: UninstallPlan, trash: Callable[[Path], None]) -> list[tuple[UninstallItem, str]]:
    """Move each planned item to the Trash. Returns (item, error) failures."""
    failures: list[tuple[UninstallItem, str]] = []
    for item in plan.items:
        if not (item.path.exists() or item.path.is_symlink()):
            continue
        try:
            trash(item.path)
        except Exception as exc:  # noqa: BLE001
            failures.append((item, str(exc)))
    return failures
