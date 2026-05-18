# Contributing to Tiny Tomato Bar

Thanks for your interest. This document covers how to report bugs, suggest features, and submit code changes.

## Code of Conduct

By participating in this project you agree to abide by the [Code of Conduct](CODE_OF_CONDUCT.md).

## Reporting Bugs

1. Search [existing issues](https://github.com/ploutonconsulting/tomato_bar/issues) first.
2. If none match, open a new issue using the **Bug report** template.
3. Include your macOS version, app version (from menu bar → About), and steps to reproduce.

## Suggesting Features

Open an issue using the **Feature request** template. Describe the problem you're solving, not just the solution.

## Submitting Code

### Prerequisites

- Xcode 15 or later
- [SwiftLint](https://github.com/realm/SwiftLint) (`brew install swiftlint`)
- macOS 14 Sonoma or later for development

### Workflow

1. Fork the repository and create a branch from `main`:
   ```bash
   git checkout -b feature/my-feature
   ```
2. Make your changes. Keep commits focused — one logical change per commit.
3. Run SwiftLint and fix all violations before opening a PR:
   ```bash
   swiftlint --fix TomatoBar/
   swiftlint lint TomatoBar/
   ```
4. Run the test suite:
   ```bash
   xcodebuild test -scheme TomatoBar -destination 'platform=macOS' -only-testing TomatoBarTests
   ```
5. If you add or remove `NSLocalizedString` keys, update all three locale files (`en.lproj`, `ko.lproj`, `zh-Hans.lproj`).
6. Open a pull request against `main` using the PR template.

### What not to touch

These files are signing-critical — do not edit them:

- `TomatoBar.xcodeproj/project.pbxproj`
- `TomatoBar.entitlements`
- `export_options.plist`

### Commit style

Follow [Conventional Commits](https://www.conventionalcommits.org/):

```
feat(timer): add overrun detection for machine sleep
fix(prefs): correct schedule picker binding
docs: update URL scheme examples
```

## Questions

For general questions, open a [Discussion](https://github.com/ploutonconsulting/tomato_bar/discussions) rather than an issue.
