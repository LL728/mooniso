"""把一次 GitHub Actions run 导出为离线可读的文本证据。

用法：
    python tools/oracle/export_ci_evidence.py --run 48988351997

为什么要有这个脚本：评审侧可能拿不到 GitHub（登录态、网络或凭据问题），
而“CI 是绿的”本身不是证据。脚本把 run 的元信息、每个作业的步骤结论、
以及关键日志行抓到本地 txt，离线打开即可核对三类流程
（风格/静态检查/构建 → 双后端测试 → 独立实现对拍）都是 success。

只依赖 gh CLI（已登录且对仓库有读权限）；不写任何密钥。
"""

import argparse
import datetime
import re
import subprocess
import sys

REPO = "LL728/mooniso"

# 关键日志：三类流程各取能证明“真的跑了且通过”的行，不整段搬运
KEY_PATTERNS = (
    "moon fmt --check",
    "moon check",
    "moon build",
    "moon test --target",
    "Total tests:",
    "ALL PASS",
    "compared=",
    "ok   udf-",
    "no work to do",
    "FAILED",
    "error",
)


def gh(args):
    proc = subprocess.run(
        ["gh"] + args, capture_output=True, text=True, encoding="utf-8", errors="replace"
    )
    if proc.returncode != 0:
        raise SystemExit("gh 调用失败：%s\n%s" % (" ".join(args), proc.stderr[-800:]))
    return proc.stdout


def jq(expr, path):
    return gh(["api", path, "--jq", expr])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run", required=True, help="run id，例如 48988351997")
    ap.add_argument("--out", default=None, help="输出路径，默认 docs/ci-evidence-<run>.txt")
    args = ap.parse_args()

    run_id = args.run
    out = args.out or ("docs/ci-evidence-%s.txt" % run_id)
    meta = jq(
        r'"id=\(.id)\nhead_sha=\(.head_sha)\nevent=\(.event)\n'
        r'branch=\(.head_branch)\nstatus=\(.status)\nconclusion=\(.conclusion)\n'
        r'created=\(.created_at)\nupdated=\(.updated_at)\nhtml=\(.html_url)"',
        "repos/%s/actions/runs/%s" % (REPO, run_id),
    )
    jobs_raw = gh(
        [
            "api",
            "repos/%s/actions/runs/%s/jobs" % (REPO, run_id),
            "--jq",
            '.jobs[]|"\\(.id)\\t\\(.name)\\t\\(.conclusion)"',
        ]
    )

    lines = []
    lines.append("mooniso CI 证据导出（离线可读）")
    lines.append("导出时间（本机）：%s" % datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"))
    lines.append("仓库：%s" % REPO)
    lines.append("")
    lines.append("== run 元信息 ==")
    lines.extend(meta.strip().splitlines())
    lines.append("")

    jobs = [row.split("\t") for row in jobs_raw.strip().splitlines() if row.strip()]
    lines.append("== 作业结论 ==")
    for _, name, concl in jobs:
        lines.append("%-16s %s" % (name, concl))
    lines.append("")

    for job_id, name, concl in jobs:
        lines.append("== 作业：%s（%s）==" % (name, concl))
        steps = gh(
            [
                "api",
                "repos/%s/actions/runs/%s/jobs" % (REPO, run_id),
                "--jq",
                '.jobs[]|select(.id==%s)|.steps[]|"  \\(.number) \\(.name) -> \\(.conclusion)"'
                % job_id,
            ]
        )
        lines.append("-- 步骤 --")
        lines.extend([s for s in steps.strip().splitlines() if s.strip()])
        lines.append("-- 关键日志行 --")
        log = subprocess.run(
            ["gh", "run", "view", "--job", job_id, "--log"],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
        if log.returncode != 0:
            lines.append("（日志下载失败：%s）" % log.stderr.strip()[-200:])
        else:
            kept = []
            for raw in log.stdout.splitlines():
                # gh 日志前缀：job<TAB>step<TAB>2026-..-..T..:..:..Z 正文
                parts = raw.split("\t")
                body = parts[-1] if parts else raw
                body = re.sub(r"^\d{4}-\d{2}-\d{2}T[\d:.]+Z ", "", body)
                if any(p in body for p in KEY_PATTERNS):
                    kept.append(body.rstrip())
            lines.extend(kept[:60])
            if not kept:
                lines.append("（未匹配到关键行，请直接看 run 页面）")
        lines.append("")

    lines.append("== 如何复核 ==")
    lines.append("gh run view %s            # 需要 gh 登录且对仓库有读权限" % run_id)
    lines.append("gh run view %s --log      # 全量日志" % run_id)
    lines.append("")
    lines.append("本文件由 tools/oracle/export_ci_evidence.py 生成；内容为当次 run 的原始结论，未手工改写。")

    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote %s (%d lines)" % (out, len(lines)))


if __name__ == "__main__":
    sys.exit(main())