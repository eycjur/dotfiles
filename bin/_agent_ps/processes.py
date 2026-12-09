"""ローカルプロセスの生存とオープンファイルを確認する。"""

from collections.abc import Callable
import os
from pathlib import Path
import subprocess


def pid_alive(pid: object) -> bool:
    if not isinstance(pid, int) or pid <= 0:
        return False
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


def make_open_checker() -> Callable[[str], bool | None]:
    """指定ファイルをいずれかのプロセスが開いているか判定するチェッカを返す。

    - Linux (/proc あり): /proc/[0-9]*/fd を 1 回だけ走査してキャッシュ
    - macOS 等 (/proc 無し): lsof で対象ファイルのみ確認しパス単位でキャッシュ
    - 判定不能時（lsof 不在・エラー等）: None を返す
    """
    proc = Path("/proc")
    if proc.is_dir():
        proc_opened: list[set[str]] = []

        def check_proc(path_str: str) -> bool | None:
            if not path_str:
                return False
            if not proc_opened:
                paths: set[str] = set()
                for fd_dir in proc.glob("[0-9]*/fd"):
                    try:
                        paths.update(os.readlink(fd) for fd in fd_dir.iterdir())
                    except OSError:
                        continue
                proc_opened.append(paths)
            try:
                return str(Path(path_str).resolve()) in proc_opened[0]
            except OSError:
                return False

        return check_proc

    lsof_cache: dict[str, bool | None] = {}

    def check_lsof(path_str: str) -> bool | None:
        if not path_str:
            return False
        try:
            p = Path(path_str).resolve()
        except OSError:
            return False
        if not p.exists():
            return False
        key = str(p)
        if key not in lsof_cache:
            try:
                res = subprocess.run(["lsof", "-F", "n", "--", key], capture_output=True, text=True, timeout=2)
                if res.returncode == 0:
                    lsof_cache[key] = any(line.startswith("n") for line in res.stdout.splitlines())
                elif res.returncode == 1 and not res.stderr.strip():
                    lsof_cache[key] = False
                else:
                    lsof_cache[key] = None
            except (OSError, subprocess.SubprocessError):
                lsof_cache[key] = None
        return lsof_cache[key]

    return check_lsof


def writable_files_by_command(command: str) -> set[Path]:
    """現在のユーザーの指定プロセスが書き込み用に開いているファイルを返す。"""
    proc = Path("/proc")
    if proc.is_dir():
        return _writable_files_proc(proc, command)
    return _writable_files_lsof(command)


def _writable_files_proc(proc: Path, command: str) -> set[Path]:
    uid = os.getuid()
    paths: set[Path] = set()
    try:
        with os.scandir(proc) as it:
            entries = list(it)
    except OSError:
        return paths

    for entry in entries:
        if not entry.name.isdigit():
            continue
        pid_dir = Path(entry.path)
        try:
            if entry.stat(follow_symlinks=False).st_uid != uid:
                continue
            comm = (pid_dir / "comm").read_text(encoding="utf-8", errors="surrogateescape").rstrip("\n")
            if not comm.startswith(command):
                continue
            fds = list((pid_dir / "fd").iterdir())
        except OSError:
            continue
        for fd in fds:
            try:
                target = os.readlink(fd)
                if not target.startswith("/"):
                    continue
                fdinfo = (pid_dir / "fdinfo" / fd.name).read_text(encoding="ascii", errors="ignore")
                flags = next(line.split()[1] for line in fdinfo.splitlines() if line.startswith("flags:"))
                # Linux の O_ACCMODE（下位 2 ビット）: O_WRONLY (1) または O_RDWR (2)
                mode = int(flags, 8) & 0o3
            except (OSError, StopIteration, ValueError, IndexError):
                continue
            if mode in (os.O_WRONLY, os.O_RDWR):
                paths.add(Path(target))
    return paths


def _writable_files_lsof(command: str) -> set[Path]:
    result = subprocess.run(
        ["lsof", "-w", "-a", "-u", str(os.getuid()), "-c", command, "-F0fan"],
        capture_output=True, timeout=3,
    )
    if result.returncode not in (0, 1) or result.stderr.strip():
        raise RuntimeError(f"lsof で開いているファイルを確認できません（終了コード {result.returncode}）")

    paths = set()
    writable = False
    for raw_field in result.stdout.split(b"\0"):
        value = os.fsdecode(raw_field.lstrip(b"\n"))
        if value.startswith(("p", "f")):
            writable = False
        elif value.startswith("a"):
            writable = value in ("au", "aw")
        elif value.startswith("n/") and writable:
            paths.add(Path(value[1:]))
    return paths
