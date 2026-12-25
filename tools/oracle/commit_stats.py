"""统计提交分布：按日期、空提交、仅格式化（空白改动）提交。

    python tools/oracle/commit_stats.py

只用 git 本地历史，不需要网络；输出可直接贴进 docs/evidence/。
"""

import collections
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")


def git(*args):
    proc = subprocess.run(["git"] + list(args), capture_output=True, text=True,
                          encoding="utf-8", errors="replace")
    if proc.returncode != 0:
        raise RuntimeError("git %s failed: %s" % (" ".join(args), proc.stderr[-400:]))
    return proc.stdout


def main():
    total = int(git("rev-list", "--count", "HEAD").strip())
    print("commits_total=%d" % total)

    by_date = collections.Counter()
    for line in git("log", "--format=%ad", "--date=short").splitlines():
        by_date[line.strip()] += 1
    print("commits_by_date (>=10):")
    for date, count in by_date.most_common():
        if count >= 10:
            print("  %s  %d" % (date, count))
    print("distinct_dates=%d" % len(by_date))

    # 空提交：树与父提交完全相同（--root 让首个提交也列出文件，避免把根提交误判为空）
    empty = []
    for sha in git("rev-list", "HEAD").split():
        files = git("diff-tree", "--root", "--no-commit-id", "--name-only", "-r", sha).strip()
        if not files:
            empty.append(sha[:7])
    print("empty_commits=%d %s" % (len(empty), "" if not empty else empty))

    # 仅格式化：改了 .mbt，但忽略空白差异后没有任何行变化
    fmt_only = []
    mbt_commits = 0
    for sha in git("rev-list", "HEAD").split():
        touched = git("diff-tree", "--no-commit-id", "--name-only", "-r", sha).split()
        if not any(name.endswith(".mbt") for name in touched):
            continue
        mbt_commits += 1
        changed = git("diff", "-w", "--name-only", sha + "^", sha, "--", "*.mbt").strip()
        if not changed:
            fmt_only.append(sha[:7])
    print("commits_touching_mbt=%d" % mbt_commits)
    print("format_only_commits=%d %s" % (len(fmt_only), "" if not fmt_only else fmt_only))

    # 文档类提交（只改 docs/ 或根 README/CHANGELOG）
    docs_only = 0
    for sha in git("rev-list", "HEAD").split():
        touched = [n for n in git("diff-tree", "--no-commit-id", "--name-only", "-r", sha).split()]
        if not touched:
            continue
        if all(n.startswith("docs/") or n in ("README.md", "CHANGELOG.md") for n in touched):
            docs_only += 1
    print("docs_only_commits=%d" % docs_only)

    print("first_commit=%s" % git("log", "--reverse", "--format=%h %ad %s",
                                  "--date=short").splitlines()[0])


if __name__ == "__main__":
    main()
