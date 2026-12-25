import json, urllib.request, datetime

ORIGIN = "https://api.github.com"


def get(url):
    req = urllib.request.Request(url, headers={
        "User-Agent": "mooniso-anonymous-evidence",
        "Accept": "application/vnd.github+json",
    })
    with urllib.request.urlopen(req, timeout=30) as resp:
        return resp.status, dict(resp.headers), json.loads(resp.read().decode())


def main():
    now = datetime.datetime.now().astimezone().strftime("%Y-%m-%d %H:%M %z")
    lines = []
    add = lines.append
    add("mooniso 公开仓库匿名访问实测（未携带任何凭据）")
    add("采集时间（本机）：" + now)
    add("采集方式：python urllib 直接请求 api.github.com，请求头只带 User-Agent，无 token")
    add("")

    status, headers, repo = get(ORIGIN + "/repos/LL728/mooniso")
    add("== GET /repos/LL728/mooniso ==")
    add("http_status=%d" % status)
    add("private=%s" % repo["private"])
    add("default_branch=%s" % repo["default_branch"])
    add("pushed_at=%s" % repo["pushed_at"])
    add("html_url=%s" % repo["html_url"])
    add("license=%s" % (repo.get("license") or {}).get("spdx_id"))
    add("")

    status, headers, commits = get(ORIGIN + "/repos/LL728/mooniso/commits?per_page=1")
    first = commits[0]
    add("== GET /repos/LL728/mooniso/commits?per_page=1 ==")
    add("http_status=%d" % status)
    add("latest_sha=%s" % first["sha"])
    add("latest_committer_date=%s" % first["commit"]["committer"]["date"])
    add("latest_committer_name=%s" % first["commit"]["committer"]["name"])
    link = headers.get("Link", "")
    last = [part for part in link.split(",") if 'rel="last"' in part]
    add("commits_link_last=%s" % (last[0].strip() if last else "(single page)"))
    add("")

    status, headers, issues = get(ORIGIN + "/repos/LL728/mooniso/issues?state=all&per_page=100")
    add("== GET /repos/LL728/mooniso/issues?state=all ==")
    add("http_status=%d returned=%d" % (status, len(issues)))
    add("")

    status, headers, pulls = get(ORIGIN + "/repos/LL728/mooniso/pulls?state=all&per_page=100")
    add("== GET /repos/LL728/mooniso/pulls?state=all ==")
    add("http_status=%d returned=%d" % (status, len(pulls)))
    add("")

    status, headers, runs = get(ORIGIN + "/repos/LL728/mooniso/actions/runs?per_page=5")
    add("== GET /repos/LL728/mooniso/actions/runs?per_page=5 ==")
    add("http_status=%d" % status)
    for run in runs["workflow_runs"][:5]:
        add("run=%s head=%s conclusion=%s created=%s event=%s" % (
            run["id"], run["head_sha"][:7], run["conclusion"], run["created_at"], run["event"]))
    add("")

    status, headers, tags = get(ORIGIN + "/repos/LL728/mooniso/tags?per_page=5")
    add("== GET /repos/LL728/mooniso/tags?per_page=5 ==")
    add("http_status=%d" % status)
    for tag in tags[:5]:
        add("tag=%s sha=%s" % (tag["name"], tag["commit"]["sha"]))
    add("")
    add("说明：以下地址可在浏览器无登录态直接打开验证")
    add("https://github.com/LL728/mooniso")
    add("https://github.com/LL728/mooniso/commits/master")
    add("https://github.com/LL728/mooniso/issues")
    add("https://github.com/LL728/mooniso/pulls")

    text = "\n".join(lines) + "\n"
    with open("docs/evidence/github-public-evidence-2026-12-25.txt", "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    print(text)


if __name__ == "__main__":
    main()
