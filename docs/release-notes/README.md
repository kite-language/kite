# Release notes

One file per release, named exactly like the git tag: `v1.1.0.md` for the tag `v1.1.0`.

When a `v*` tag is pushed, the `release` workflow builds the archives and publishes the GitHub release **using the notes of that
tag as the release text** (`scripts/release-notes.sh v1.1.0`): nothing is typed by hand on the release page. The release fails
early if the file is missing or malformed, and the `CI` workflow checks on every push that the notes of the version in
`compiler/kite.toml` exist (`scripts/release-notes.sh --check`).

## Writing the notes for a new version

1. Bump `version` in `compiler/kite.toml` (and the other manifests, see `docs/versions.md`).
2. Copy the last file to `docs/release-notes/v<new version>.md` and rewrite it. The first line must be `# Kite <version>`
   (`# Kite 1.2.0` for 1.2.0), the file must not be empty and must not contain `TODO`.
3. Keep the technical detail in `CHANGELOG.md`; the release notes are for people who install Kite: what is new, what changed
   for existing programs, what is known not to work, how to install.
4. Commit, then tag: `git tag v1.2.0 && git push origin v1.2.0`.

## Index

- [v1.7.0](v1.7.0.md)
- [v1.6.1](v1.6.1.md)
- [v1.6.0](v1.6.0.md)
- [v1.5.0](v1.5.0.md)
- [v1.4.2](v1.4.2.md)
- [v1.4.1](v1.4.1.md)
- [v1.4.0](v1.4.0.md)
- [v1.3.0](v1.3.0.md)
- [v1.2.1](v1.2.1.md)
- [v1.2.0](v1.2.0.md)
- [v1.1.0](v1.1.0.md)
- [v1.0.0](v1.0.0.md)
