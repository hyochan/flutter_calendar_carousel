# Contributing

Thanks for helping improve `flutter_calendar_carousel`. Bug reports, fixes,
documentation, and focused features are all welcome.

## Reporting a problem

Open an issue with the bug report form. A minimal widget that reproduces the
problem, the package version, and the output of `flutter --version` are what
make a report actionable. Report security problems privately as described in
the [security policy](SECURITY.md).

## Setting up

The package supports the Flutter and Dart versions declared under
`environment` in [`pubspec.yaml`](../pubspec.yaml). Develop on the current
stable Flutter release.

```shell
flutter pub get
(cd example && flutter pub get)
```

The `example/` app consumes the package through a path dependency, so it picks
up local library changes immediately:

```shell
cd example
flutter run
```

## Making a change

- Keep the public API compatible. Exported types, constructor parameters,
  callbacks, defaults, and date-selection behavior are public contracts.
  Discuss a breaking change in an issue first.
- Reproduce a bug with a failing test before fixing it, and keep that test as
  the regression test.
- Keep a pull request to one topic.
- Describe user-visible changes under `## [Unreleased]` in `CHANGELOG.md`. Do
  not edit released sections or the `version:` field; the release workflow
  owns both.
- Do not edit lockfiles or native project files by hand when a Flutter,
  CocoaPods, or Gradle command can regenerate them.

## Checks

Run these before opening a pull request. CI runs the same checks and also
enforces 95% line coverage.

```shell
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
(cd example && flutter analyze && flutter test)
```

When the example's dependencies or native projects change, also build it:

```shell
(cd example && flutter build apk --debug)
```

## Commits and pull requests

- Write commit messages and pull request text in English, using
  [Conventional Commits](https://www.conventionalcommits.org/), for example
  `fix(paging): keep the focused week after a locale change`.
- Link the issue a pull request fixes.
- Maintainers merge and release. Releases are cut by the release workflow and
  published to pub.dev automatically.

Coding agents working in this repository follow [`AGENTS.md`](../AGENTS.md).
