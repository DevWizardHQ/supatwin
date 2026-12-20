# Contributing to SupaTwin

Start with a small, reproducible issue. Discuss changes to reset scope, permissions, authentication or supported platforms before implementing them. See the [code of conduct](CODE_OF_CONDUCT.md).

## Develop locally

Fork the repository, create a branch such as `fix/restore-order`, and keep changes compatible with Bash 3.2 on macOS. Use LF endings for shell files. Run `bash install.sh` for the CLI dependencies. Database tests additionally require Python 3 and local PostgreSQL server tools on PATH. Run them as a non-root user on macOS or Linux.

```sh
bash tests/install.sh
bash tests/update.sh
export PATH="$(pg_config --bindir):$PATH"
bash tests/postgres.sh
```

Installer tests use a temporary home. Set TEST_AUTO_INSTALL=1 only on a disposable runner where package installation is allowed. Database tests create a temporary cluster on a private Unix socket, use synthetic rows and scripted menu choices, and stop the cluster on exit. Never supply production credentials.

## Review checklist

- Include a regression test for a bug. Exercise cancellation and rollback for destructive changes.
- Keep command output, fixtures, screenshots and Git history free of credentials, real project references, database archives and customer data.
- Explain platform coverage and any untested paths. Document changes to the CLI, archive format or required permissions.
- Use a Conventional Commit title and open a focused pull request against main. Wait for CI before merging.

See [security reporting](SECURITY.md) for sensitive findings.

## Updating the one-command installers

Use the exact version tag as the entire GitHub release title (e.g. `v0.1.0`). Put release notes in the body. Publish the standalone executable as `supatwin` alongside the archives and include all three files in `SHA256SUMS`. Verify the release before updating the installers. Update the version, full commit and archive SHA-256 in both `get.sh` and `get.ps1` together with the expected version in `tests/install.sh`. The Bash fallback uses the tar.gz asset and PowerShell uses the ZIP. Installer tests require network access to the public release.
