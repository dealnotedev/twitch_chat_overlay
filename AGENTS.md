# Project language

Use English throughout this repository, even when the request is in another
language. This applies to file and directory names, documentation, research
notes, code, comments, logs, test names and examples, commit messages,
changelogs, and release notes. Use the English UI labels in documentation.

Preserve the Ukrainian translations in the overlay and updater, including
native UI strings and tests that verify localized behavior. Use English for
ordinary test data. Edit Flutter translations in the ARB catalogs and
regenerate the localization files with `flutter gen-l10n` in the relevant app.

Before committing, review the changed files for non-English text. Translate
any project prose and keep localized text only where the feature requires it.
