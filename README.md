# Choose With stats

Collected once a day by the **Collect stats** workflow (`.github/workflows/stats.yml`
on main). **[SUMMARY.md](SUMMARY.md)** has the latest numbers; the CSV files keep the
history.

- `downloads.csv`: total downloads per release file, each day. Files ending in
  `-homebrew.zip` are Homebrew installs; the others are direct downloads (from 1.2.0 on).
- `repo.csv`: stars, forks and watchers.
- `views.csv`, `clones.csv`, `referrers.csv`: repo traffic. GitHub keeps only 14 days,
  so these exist only while the `STATS_TOKEN` secret is set.

## Turning on traffic stats

GitHub's built-in workflow token can't read traffic, so the workflow needs a token:

1. GitHub → Settings → Developer settings → Fine-grained tokens → **Generate new token**.
   Repository access: only `tombigel/ChooseWith`. Permissions: **Administration: Read-only**.
2. In this repo: Settings → Secrets and variables → Actions → **New repository secret**,
   named `STATS_TOKEN`, with the token as its value.
