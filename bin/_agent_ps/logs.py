"""エージェント監視コマンド共通のログ読み取り。"""

from datetime import datetime
import errno
import json
import os
from pathlib import Path
import stat
from typing import BinaryIO


def open_log(path: Path) -> BinaryIO:
    """リンクや端末・FIFO をログとして開かない。"""
    fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    try:
        if not stat.S_ISREG(os.fstat(fd).st_mode):
            raise OSError(errno.EINVAL, "ログが通常ファイルではありません", str(path))
        return os.fdopen(fd, "rb")
    except BaseException:
        os.close(fd)
        raise


def read_tail(path: Path, size: int = 65536) -> str:
    try:
        with open_log(path) as f:
            f.seek(max(0, os.fstat(f.fileno()).st_size - size))
            return f.read().decode("utf-8", errors="ignore")
    except OSError:
        return ""


def json_object(raw: object) -> dict:
    if not isinstance(raw, (str, bytes)):
        return {}
    try:
        value = json.loads(raw)
    except ValueError:
        return {}
    return value if isinstance(value, dict) else {}


def parse_ts(v: object) -> float | None:
    if isinstance(v, (int, float)):
        return v / 1000.0 if v > 1e11 else float(v)
    if isinstance(v, str) and v:
        try:
            return datetime.fromisoformat(v.replace("Z", "+00:00")).timestamp()
        except ValueError:
            return None
    return None

