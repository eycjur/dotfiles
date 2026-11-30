"""エージェント監視コマンドの CLI とツリー表示。"""

from __future__ import annotations

import argparse
from collections.abc import Callable
from dataclasses import dataclass, field
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time
import unicodedata

ICONS = {"session": "💻", "agent": "🤖", "shell": "🐚", "monitor": "👀", "workflow": "🔀"}


@dataclass(frozen=True)
class Status:
    symbol: str
    label: str
    color: str


RUNNING = Status("●", "実行中", "32")
COMPLETED = Status("✓", "完了", "90")
FAILED = Status("✗", "失敗", "31")
WAITING = Status("◐", "待機", "33")
CLOSED = Status("○", "終了", "90")


@dataclass(eq=False)
class Node:
    kind: str
    name: str
    status: Status
    active: bool
    elapsed: str = ""
    model: str = ""
    model_color: str = ""
    cwd: str = ""
    details: Callable[[], list[str]] | None = None
    children: list[Node] = field(default_factory=list)


def terminal_text(text: str) -> str:
    return "".join(char if char.isprintable() else " " for char in text)


def char_width(char: str) -> int:
    return 2 if unicodedata.east_asian_width(char) in "WF" else 1


def width(text: str) -> int:
    return sum(map(char_width, text))


def pad(text: str, columns: int) -> str:
    return text + " " * max(0, columns - width(text))


def wrap(text: str, columns: int, limit: int = 1) -> list[str]:
    if columns <= 1:
        return ["…" if text else ""]
    lines = []
    row = []
    used = 0
    for char in terminal_text(text):
        size = char_width(char)
        if used + size > columns:
            if len(lines) + 1 == limit:
                if used == columns:
                    row.pop()
                return [*lines, "".join(row) + "…"]
            lines.append("".join(row))
            row, used = [], 0
        row.append(char)
        used += size
    return [*lines, "".join(row)]


def duration(seconds: float) -> str:
    minutes, seconds = divmod(max(0, int(seconds)), 60)
    if minutes >= 60:
        hours, minutes = divmod(minutes, 60)
        return f"{hours}h{minutes:02d}m"
    return f"{minutes}m{seconds:02d}s" if minutes else f"{seconds}s"


def short_cwd(cwd: str) -> str:
    home = str(Path.home())
    return "~" + cwd[len(home):] if cwd == home or cwd.startswith(home + "/") else cwd


def render_tree(
    roots: list[Node], *, show_all: bool, verbose: bool, color: bool, columns: int,
    empty: str, empty_tasks: str = "",
) -> str:
    def paint(text: str, code: str) -> str:
        return f"\033[{code}m{text}\033[0m" if color and code else text

    visible: set[Node] = set()

    def include(node: Node) -> int:
        hidden = sum(include(child) for child in node.children)
        if show_all or node.active or any(child in visible for child in node.children):
            visible.add(node)
            return hidden
        return hidden + 1

    def walk(children: list[Node], prefix: str):
        shown = [child for child in children if child in visible]
        for index, node in enumerate(shown):
            last = index == len(shown) - 1
            head = prefix + ("└─" if last else "├─")
            continuation = prefix + ("   " if last else "│  ")
            yield node, head, continuation
            yield from walk(node.children, continuation)

    sections = []
    for root in roots:
        hidden = include(root)
        if root not in visible:
            continue
        if root.kind == "session":
            sections.append((root, hidden, list(walk(root.children, "  "))))
        else:
            sections.append((None, hidden, list(walk([root], ""))))
    if not sections:
        return empty

    def kind_label(node: Node) -> str:
        return terminal_text(f"{ICONS.get(node.kind.partition('(')[0], '·')} {node.kind}")

    rows = [row for _, _, section in sections for row in section]
    head_width = max((width(head) for _, head, _ in rows), default=0)
    status_width = max((width(f"{node.status.symbol} {node.status.label}") for node, _, _ in rows), default=0)
    time_width = max((width(node.elapsed) for node, _, _ in rows), default=0)
    kind_width = max((width(kind_label(node)) for node, _, _ in rows), default=0)
    model_width = max((width(terminal_text(node.model)) for node, _, _ in rows), default=0)
    offset = head_width + status_width + kind_width + 5
    offset += time_width + 2 if time_width else 0
    offset += model_width + 2 if model_width else 0
    text_width = max(8, columns - offset)

    output = []
    for root, hidden, section in sections:
        if root is not None:
            label = "  ".join(filter(None, (f"💻 {root.name}", root.status.label, root.model, short_cwd(root.cwd))))
            note = f"  完了 {hidden} 件（-a で表示）" if hidden else ""
            if width(note) + 10 > columns:
                note = ""
            symbol = paint(root.status.symbol, root.status.color)
            title = wrap(label, max(1, columns - 2 - width(note)))[0]
            output.append(f"{symbol} {title}{paint(note, '90') if note else ''}")
        for node, head, continuation in section:
            label = f"{node.status.symbol} {node.status.label}"
            fields = [head.ljust(head_width, "─") + " ", paint(pad(label, status_width), node.status.color), "  "]
            if time_width:
                fields.extend((" " * (time_width - width(node.elapsed)), node.elapsed, "  "))
            fields.extend((pad(kind_label(node), kind_width), "  "))
            if model_width:
                fields.extend((paint(pad(terminal_text(node.model), model_width), node.model_color), "  "))
            name_lines = wrap(node.name, text_width, 3 if verbose and node.kind == "shell" else 1)
            output.append("".join(fields) + name_lines[0])
            if any(child in visible for child in node.children):
                continuation += "│"
            indent = pad(continuation, offset)
            output.extend(indent + line for line in name_lines[1:])
            details = node.details() if node.details else []
            if node.kind == "shell":
                details = details[-(4 if verbose else 1):]
            for detail in details:
                for line in wrap(detail, text_width, 3 if verbose else 1):
                    output.append(indent + paint(line, "90"))
        output.append("")
    if not rows and empty_tasks:
        output.append(empty_tasks)
    return "\n".join(output).rstrip()


def run_monitor(
    collect: Callable[[bool, float], list[Node]], *, description: str, empty: str, empty_tasks: str = "",
) -> int:
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("-a", "--all", action="store_true", help="終了済みのセッションとタスクも表示")
    parser.add_argument("-v", "--verbose", action="store_true", help="補足とシェル出力を長く表示")
    parser.add_argument("-1", dest="once", action="store_true", help="1 回だけ表示して終了")
    args = parser.parse_args()

    color = sys.stdout.isatty()
    once = args.once or not color
    try:
        while True:
            screen = render_tree(
                collect(args.all, time.time()), show_all=args.all, verbose=args.verbose, color=color,
                columns=shutil.get_terminal_size((120, 24)).columns, empty=empty, empty_tasks=empty_tasks,
            )
            print(screen if once else "\033[H\033[2J" + screen, flush=True)
            if once:
                return 0
            time.sleep(3)
    except KeyboardInterrupt:
        return 0
    except BrokenPipeError:
        with open(os.devnull, "wb") as sink:
            os.dup2(sink.fileno(), sys.stdout.fileno())
        return 0
    except (OSError, RuntimeError, subprocess.TimeoutExpired) as error:
        print(f"{parser.prog}: {error}", file=sys.stderr)
        return 1
