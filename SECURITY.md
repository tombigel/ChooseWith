# Security

If you find a security issue in Choose With, please report it privately through
GitHub: open the repo's **Security** tab and choose
[Report a vulnerability](https://github.com/tombigel/ChooseWith/security/advisories/new).
Please don't open a public issue for it.

Fixes go into the latest release, so only the latest version is supported.

Choose With makes no network connections. The parts most worth a look are how it
reads settings files (Import and iCloud sync) and how it changes default apps.
