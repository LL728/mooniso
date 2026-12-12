"""导出“匿名可访问”与“工程记录”两类公开证据，供离线核对。

用未登录的 HTTP 客户端（不带任何 token / cookie）抓 GitHub 公开页面与 API：
  1. 仓库首页与 /commits/master 的 HTTP 状态与页面标题 —— 证明匿名可访问；
  2. 未登录 API 的提交列表（分页抓全）—— 证明历史未被压平，跨多个日期；
  3. Issues / PR 列表 —— 若确实没有，如实记 0，不伪造工单。

输出：docs/evidence/github-public-evidence.txt（纯文本，离线可打开）。
"""

import json
import os
import re
import sys
import urllib.error
import urllib.request

REPO = "LL728/mooniso"
OUT = os.path.join("docs", "evidence", "github-public-evidence.txt")
UA = {"User-Agent": "Mozilla/5.0 (compatible; mooniso-evidence/1.0)"}


def get(url, timeout=30):
    """不带任何认证的 GET。返回 (status, final_url, body_text)。"""
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.status, resp.geturl(), resp.read().decode("utf-8", "replace")


def try_get(url):
    try:
        return get(url)
    except urllib.error.HTTPError as e:
        return e.code, url, e.read().decode("utf-8", "replace")
    except Exception as e:  # 网络不可达时也要留痕，不静默
        return None, url, "ERR: %s" % e


def title_of(html):
    m = re.search(r"(?is)<title>(.*?)</title>", html)
    return re.sub(r"\s+", " ", m.group(1)).strip() if m else "(no title)"


def api(path):
    status, _, body = try_get("https://api.github.com" + path)
    if status != 200:
        return status, None
    return status, json.loads(body)


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    lines = ["mooniso 公开可访问性与工程记录证据（匿名、无 token）", ""]

    lines.append("== 1. 匿名访问仓库页面 ==")
    for url in ("https://github.com/%s" % REPO, "https://github.com/%s/commits/master" % REPO):
        status, final, html = try_get(url)
        lines.append("GET %s" % url)
        lines.append("  status=%s" % status)
        lines.append("  final=%s" % final)
        lines.append("  title=%s" % (title_of(html) if status == 200 else "(n/a)"))
        if status == 200:
            lines.append("  bytes=%d" % len(html))
    lines.append("")

    lines.append("== 2. 未登录 API：提交列表（历史是否被压平）==")
    commits, page = [], 1
    while page <= 3:
        status, data = api("/repos/%s/commits?per_page=100&page=%d" % (REPO, page))
        lines.append("GET /repos/%s/commits?per_page=100&page=%d -> status=%s count=%s"
                     % (REPO, page, status, len(data) if data is not None else "n/a"))
        if not data:
            break
        commits.extend(data)
        if len(data) < 100:
            break
        page += 1

    if commits:
        dates = [c["commit"]["committer"]["date"] for c in commits]
        lines.append("  commits_total=%d" % len(commits))
        lines.append("  newest=%s %s" % (commits[0]["sha"][:7], dates[0]))
        lines.append("  oldest=%s %s" % (commits[-1]["sha"][:7], dates[-1]))
        lines.append("  distinct_days=%d" % len({d[:10] for d in dates}))
        lines.append("  page1_first_10:")
        for c in commits[:10]:
            lines.append("    %s %s %s" % (c["sha"][:7], c["commit"]["committer"]["date"],
                                           c["commit"]["message"].splitlines()[0][:70]))
        lines.append("  last_5:")
        for c in commits[-5:]:
            lines.append("    %s %s %s" % (c["sha"][:7], c["commit"]["committer"]["date"],
                                           c["commit"]["message"].splitlines()[0][:70]))
    lines.append("")

    lines.append("== 3. Issues / PR ==")
    for kind, path in (("issues", "/repos/%s/issues?state=all&per_page=100" % REPO),
                       ("pulls", "/repos/%s/pulls?state=all&per_page=100" % REPO)):
        status, data = api(path)
        lines.append("GET %s -> status=%s count=%s" % (path, status,
                                                       len(data) if data is not None else "n/a"))
        if data:
            for item in data[:10]:
                lines.append("    #%s %s" % (item.get("number"), item.get("title", "")[:70]))
    lines.append("")

    lines.append("== 4. 结论 ==")
    lines.append("上列状态与计数均为当次实际抓取；若 Issues/PR 计数为 0，则本项目的工程记录")
    lines.append("依赖直接提交到 master + CHANGELOG.md，不使用工单系统。")

    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote %s" % OUT)
    print("\n".join(lines[:6]))


if __name__ == "__main__":
    sys.exit(main())