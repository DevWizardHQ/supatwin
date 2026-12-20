# Changelog

## 0.2.1

- Refuse a second clone into the same target while one is still running, instead of failing on a lock timeout.
- When the reset times out on a lock, list the sessions holding locks on the target.
- Truncate empty Auth and Storage tables that reference restored tables, such as `storage.iceberg_namespaces`, and refuse a nonempty one.

## 0.2.0

- Check for stable releases, install a verified CLI and roll back one version offline.
- Choose daily prompts, automatic updates or manual checks only.
- Keep the previous command when reinstalling a different version.

## 0.1.1

- Skip unavailable PostgreSQL wrappers and use the first working executable for each client during installation and cloning.
- Show client paths in `supatwin doctor` and preserve PostgreSQL diagnostics when an archive cannot be opened.

## 0.1.0

First public release. Includes interactive setup, separate source and target profiles, reusable local dumps, schema-aware Auth and Storage data import, optional NOLOGIN policy roles and transactional reset and restore. See the [recovery notes](README.md#files-and-recovery) before using a target with existing data.
