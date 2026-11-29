#!/usr/bin/env python3
"""Collects download and traffic numbers into CSV files, for the daily stats job.

    python3 tools/collect-stats.py <data-folder>

Environment:
    REPO          owner/name (default tombigel/ChooseWith)
    GITHUB_TOKEN  any token: release downloads, stars, forks, watchers
    STATS_TOKEN   optional fine-grained token with read access to the repo's
                  Administration: adds views, clones and referrers, which GitHub
                  only keeps for 14 days (hence collecting them daily)

Files in the data folder (each run adds today's numbers; re-running a day replaces it):
    downloads.csv   date, release, asset, channel (homebrew/direct), total downloads so far
    repo.csv        date, stars, forks, watchers
    views.csv       day, views, unique visitors     (merged: GitHub's 14-day window)
    clones.csv      day, clones, unique cloners     (merged the same way)
    referrers.csv   date, site, views, unique visitors (last 14 days, as of date)
    SUMMARY.md      the latest numbers, readable on GitHub
"""

import csv
import datetime
import json
import os
import sys
import urllib.request

REPO = os.environ.get("REPO", "tombigel/ChooseWith")
TODAY = datetime.date.today().isoformat()
OUT = sys.argv[1] if len(sys.argv) > 1 else "stats"


def api(path, token):
    req = urllib.request.Request("https://api.github.com/" + path)
    req.add_header("Accept", "application/vnd.github+json")
    req.add_header("User-Agent", "choosewith-stats")
    if token:
        req.add_header("Authorization", "Bearer " + token)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def read(name):
    path = os.path.join(OUT, name)
    if not os.path.exists(path):
        return []
    with open(path, newline="") as f:
        return list(csv.DictReader(f))


def write(name, fields, rows):
    with open(os.path.join(OUT, name), "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
        w.writeheader()
        w.writerows(rows)


def replace_today(name, fields, new_rows):
    """Keeps earlier days and replaces today's rows."""
    rows = [r for r in read(name) if r["date"] != TODAY] + new_rows
    write(name, fields, rows)


def merge_days(name, fields, days):
    """Merges GitHub's per-day counts (it reports the last 14 days) by day."""
    by_day = {r["day"]: r for r in read(name)}
    for d in days:
        by_day[d["day"]] = d
    write(name, fields, [by_day[k] for k in sorted(by_day)])


def channel(asset_name):
    return "homebrew" if "-homebrew" in asset_name else "direct"


def main():
    os.makedirs(OUT, exist_ok=True)
    token = os.environ.get("GITHUB_TOKEN")
    stats_token = os.environ.get("STATS_TOKEN")

    # Downloads per release asset (totals so far).
    releases = api(f"repos/{REPO}/releases?per_page=100", token)
    downloads = []
    for rel in releases:
        for a in rel.get("assets", []):
            downloads.append({"date": TODAY, "release": rel["tag_name"], "asset": a["name"],
                              "channel": channel(a["name"]), "downloads": a["download_count"]})
    replace_today("downloads.csv", ["date", "release", "asset", "channel", "downloads"], downloads)

    repo = api(f"repos/{REPO}", token)
    replace_today("repo.csv", ["date", "stars", "forks", "watchers"],
                  [{"date": TODAY, "stars": repo["stargazers_count"], "forks": repo["forks_count"],
                    "watchers": repo["subscribers_count"]}])

    traffic = None
    if stats_token:
        views = api(f"repos/{REPO}/traffic/views", stats_token)
        clones = api(f"repos/{REPO}/traffic/clones", stats_token)
        refs = api(f"repos/{REPO}/traffic/popular/referrers", stats_token)
        merge_days("views.csv", ["day", "views", "uniques"],
                   [{"day": v["timestamp"][:10], "views": v["count"], "uniques": v["uniques"]} for v in views["views"]])
        merge_days("clones.csv", ["day", "clones", "uniques"],
                   [{"day": v["timestamp"][:10], "clones": v["count"], "uniques": v["uniques"]} for v in clones["clones"]])
        replace_today("referrers.csv", ["date", "referrer", "views", "uniques"],
                      [{"date": TODAY, "referrer": r["referrer"], "views": r["count"], "uniques": r["uniques"]} for r in refs])
        traffic = (views, refs)

    # Readable summary.
    total = {"direct": 0, "homebrew": 0}
    for d in downloads:
        total[d["channel"]] += d["downloads"]
    lines = [f"# Choose With stats — {TODAY}", "",
             "| | |", "|---|---|",
             f"| Downloads, all releases | **{total['direct'] + total['homebrew']}** |",
             f"| · direct (website / GitHub) | {total['direct']} |",
             f"| · Homebrew | {total['homebrew']} |",
             f"| Stars · forks · watchers | {repo['stargazers_count']} · {repo['forks_count']} · {repo['subscribers_count']} |",
             "", "Homebrew's official list needs 75 stars, or 30 forks or watchers.", "",
             "## Downloads by release", "", "| Release | Direct | Homebrew |", "|---|---|---|"]
    per = {}
    for d in downloads:
        per.setdefault(d["release"], {"direct": 0, "homebrew": 0})[d["channel"]] += d["downloads"]
    for tag, c in per.items():
        lines.append(f"| {tag} | {c['direct']} | {c['homebrew']} |")
    lines += ["", "Before 1.2.0, Homebrew installs and direct downloads share one file, so they're counted together as direct."]
    if traffic:
        views, refs = traffic
        lines += ["", "## Last 14 days", "",
                  f"Repo page views: {views['count']} ({views['uniques']} unique visitors)", "",
                  "| Referring site | Views | Unique |", "|---|---|---|"]
        lines += [f"| {r['referrer']} | {r['count']} | {r['uniques']} |" for r in refs] or ["| (none) | | |"]
    else:
        lines += ["", "_Views, clones and referrers need the STATS_TOKEN secret; see the README in this branch._"]
    with open(os.path.join(OUT, "SUMMARY.md"), "w") as f:
        f.write("\n".join(lines) + "\n")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
