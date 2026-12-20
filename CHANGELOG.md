# Changelog

## 0.1.1

- Skip unavailable PostgreSQL wrappers and use the first working executable for each client during installation and cloning.
- Show client paths in `supatwin doctor` and preserve PostgreSQL diagnostics when an archive cannot be opened.

## 0.1.0

First public release. Includes interactive setup, separate source and target profiles, reusable local dumps, schema-aware Auth and Storage data import, optional NOLOGIN policy roles and transactional reset and restore. See the [recovery notes](README.md#files-and-recovery) before using a target with existing data.
