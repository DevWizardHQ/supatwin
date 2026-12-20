# SupaTwin

[![Tests](https://github.com/DevWizardHQ/supatwin/actions/workflows/test.yml/badge.svg)](https://github.com/DevWizardHQ/supatwin/actions/workflows/test.yml)
[![Release](https://img.shields.io/github/v/release/DevWizardHQ/supatwin)](https://github.com/DevWizardHQ/supatwin/releases/latest)
[![MIT license](https://img.shields.io/github/license/DevWizardHQ/supatwin)](LICENSE)
[![Sponsor SupaTwin](https://img.shields.io/badge/Sponsor-SupaTwin-238636)](SPONSOR.md)

**Clone a Supabase Postgres database into a development or staging project from your terminal.** SupaTwin uses PostgreSQL's native dump and restore tools. Take a fresh snapshot or reuse a local archive without reconnecting to the source.

> [!WARNING]
> **The target is reset.** Use a separate, disposable target. Back up the target first. A successful clone removes target-only application schemas and data. Treat dumps as sensitive executable input and use only trusted archives.

## Install with one command

Run the command for your terminal. The [Bash installer](get.sh) and [PowerShell installer](get.ps1) clone the pinned release into a temporary directory, verify its commit and remove the temporary files afterward. Without Git, they download a checksum-verified release archive. Review the linked scripts before running remote code.

### macOS, Linux, WSL 2 and Git Bash

```sh
bash -c "$(curl -fsSL https://devwizardhq.github.io/supatwin/get.sh)"
```

### Windows PowerShell

```powershell
irm https://devwizardhq.github.io/supatwin/get.ps1 | iex
```

On x64 Windows the installer can use WinGet to install Git for Windows. It adds a launcher for PowerShell and CMD.

### Manual installation

Download the [latest release](https://github.com/DevWizardHQ/supatwin/releases/latest), extract it and run `bash install.sh` or `.\install.ps1` from the extracted folder. Use Git Bash if your PowerShell policy blocks scripts.

For WSL 2, run the Linux installer inside your distribution. Keep your Linux and Windows installations separate.

| Environment | Dependency setup |
| --- | --- |
| macOS | Homebrew, libpq and Gum. The installer offers to bootstrap Homebrew if missing. |
| Linux and WSL 2 | apt, dnf, pacman or zypper for PostgreSQL clients and utilities. Gum is verified against a pinned SHA-256 digest on x64 and ARM64. |
| Windows x64 | Git Bash, verified Gum and EnterpriseDB binaries. No PostgreSQL service is started. |

The installer asks before installing missing dependencies. A package manager may require administrator access. Run the installer as your own user. Choose an absolute dump folder or press Enter for `~/SupaTwin/dumps`. Reopen your terminal if PATH changed.

```sh
supatwin doctor       # Print versions and paths without connecting
supatwin              # Start the interactive clone
supatwin configure    # Change the dump folder
supatwin --help
```

## Update SupaTwin

If you have v0.1.x, rerun the one-command installer once to get the updater. Press Enter to keep the current dumps folder. From v0.2.0 onward, use these commands.

| Command | Behavior |
| --- | --- |
| `supatwin update --check` | Show whether GitHub has a newer stable version. |
| `supatwin update` | Ask before downloading and installing the latest CLI. |
| `supatwin update --rollback` | Restore the previous executable once, without a network connection. |
| `supatwin configure --updates ask` | Check on interactive launch at most once every 24 hours and ask before installing. This is the default. |
| `supatwin configure --updates auto` | Install verified updates automatically during the daily launch check. |
| `supatwin configure --updates off` | Disable startup checks. Manual updates remain available. |

Startup checks contact GitHub before opening the menu. They send no database credentials or dump contents. Offline checks time out after five seconds and the menu remains usable. There is no background service.

The updater checks the CLI against the SHA-256 digest published with the release, checks its syntax and version, and replaces only the executable. It keeps one previous copy in `~/.local/bin/supatwin.previous`. Rollback to v0.1.x also restores its older command set. To stay on a previous version, turn off automatic checks before rollback. Rerun the installer to repair dependencies or the Windows launcher.

## Clone a database

1. In the Supabase dashboard, open **Connect** for each project. Prefer a direct database connection or the session pooler. Use the database password. API keys are not database credentials.
2. Choose **New dump**. Enter the source host, port, database, user and password. Use the connection once or save a profile. A label identifies the archive.
3. Choose a separate target. Compare both project references before selecting **Wipe & restore**. Cancel is the default.
4. Review any skipped managed tables or columns and any missing policy roles. Declining either prompt stops before reset.
5. Check the run log, important row counts, grants, row-level security policies and sign-in behavior before connecting an application.

To repeat a restore, choose **Import an existing dump** and select a snapshot by date and size. Only folders containing a completed `db.dump` appear. The source stays offline. To point one run at a different archive folder, use `SUPATWIN_DUMPS="/absolute/path" supatwin` in Bash.

## What gets copied?

| Component | Behavior |
| --- | --- |
| Application schemas | Drops accessible application schemas with CASCADE, including schemas owned through inherited roles. Restores selected definitions, rows, policies and available grants. Object ownership may change. |
| Auth and Storage | Loads matching tables, writable columns and sequences. Logs incompatible fields and skips managed migration tables. Existing managed definitions stay in place. |
| Missing policy roles | Offers to create supported names as cluster-wide NOLOGIN roles. No passwords, role memberships or login access are copied. Other missing grant recipients can stop a restore. |
| Storage files and project configuration | Object bytes, API keys, Edge Functions, provider settings and external services are outside the database clone. |

SupaTwin is independent of Supabase. It targets Supabase-style schemas and does not provide complete disaster recovery or automatic anonymization.

## Files and recovery

- Each run uses a private directory under the selected folder. A partial archive becomes `db.dump` only after pg_dump succeeds. Reimports add a separate run log. Allow space for the uncompressed SQL as well as the archive.
- Saved profiles contain **plaintext passwords** under `~/.config/supatwin/connections` or the XDG configuration directory. Use one-time connections on shared machines. Restrict access through Windows ACLs where applicable.
- Ctrl+C requests cancellation. Reset and restore share one transaction. If the connection fails during commit, inspect the target before retrying. PostgreSQL sequence updates and external trigger effects may survive rollback.
- If a target-only Auth or Storage table references a table being restored, SupaTwin locks it and checks that it is empty before including it in the same reset. A nonempty table or an unsafe visibility check stops the transaction. Use a compatible target or a dump containing the missing data.
- If the target disallows disabling triggers, triggers run during managed data import. If a schema or lock error occurs, inspect the log before retrying. Large restores can exceed the server's lock budget.
- Use a pg_dump version at least as new as the source. Restore into a compatible target. Distribution defaults can lag behind hosted PostgreSQL versions.
- To uninstall, remove the optional rollback copy, `~/.local/bin/supatwin`, the optional `supatwin.cmd` launcher and `~/.local/share/supatwin`. Remove profiles or backups separately only if you no longer need them.

## Community

[Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Security](SECURITY.md) · [Support](SUPPORT.md) · [Sponsor](SPONSOR.md) · [Changelog](CHANGELOG.md)

Released under the [MIT license](LICENSE) by [DevWizard](https://github.com/DevWizardHQ).
