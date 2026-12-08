<!-- markdownlint-disable-file MD024 -->
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- **Project Management:** Epic and Job Story GitHub issue templates and project management documentation, ported from the `way_of_working-project_management-card_epic_job_story` plugin. Opt in with `require 'way_of_working/project_management/card_epic_job_story'`, then run `way_of_working init project_management`. Its GitHub audit rule also checks for the `epic` and `job-story` labels the templates apply, and creates them with `--fix`.
- **GitHub Audit:** plugin rules can call `repo_file_matches_source_file?(path)` to check a file is exactly the template, ignoring line endings and blank space at the end.
- **GitHub Audit:** `source_root` is now inherited, so a plugin's shared base rule class can set it for all its rules.
- **GitHub Audit:** Code of Conduct, Decision Records, Pull Request Template, Versioning and README Badge can now be fixed with `--fix`, the same way as Inclusive Language — by re-running the feature's own `init` generator against a scratch clone and opening a pull request with whatever it wrote or changed.

### Changed

- **Inclusive Language:** the generated workflow now uses `actions/checkout` v7.0.1 and `jdx/mise-action` v5.5.0, pinned to commit SHAs instead of tags. Existing repos will fail the GitHub audit rule until they rerun `way_of_working init inclusive_language`.
- **Changelog:** generated changelogs now follow [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/) (previously 1.0.0).
- **Decision Records:** `way_of_working new decision_record` filenames now keep only letters and digits from the title, joined by dashes, e.g. "Use Ruby 3.4" gives `use-ruby-3-4` (was `use-ruby-3.4`). A title with no letters or digits is rejected. To revoke a record created by an earlier version, pass a title that gives its filename.

### Deprecated

- **GitHub Audit:** `repo_file_contains_source_file?` warns that it will be removed in 3.0. Use `repo_file_matches_source_file?`, or `repo_file_contains?(path, text)` for a deliberate partial match.
- **GitHub Audit:** support for rules that define `valid?` instead of `validate` will be removed in 3.0. The existing notice now gives that version and goes to stderr, like other deprecation warnings.

### Fixed

- **Plugins:** a `way_of_working-*` gem whose `plugin.rb` fails to load (e.g. it has no `plugin.rb`, or its dependencies conflict) is now skipped with a warning, instead of stopping `require 'way_of_working'` and every CLI command.
- **Config:** `way_of_working config set` now refuses, with a clear error, to set a key under one that already holds a value (e.g. `code_of_conduct.contact_method.x` when `code_of_conduct.contact_method` is set). Before, it crashed, or silently changed the stored value. It also refuses to overwrite a config file that isn't key/value pairs.
- **Rake tasks:** `require 'way_of_working/tasks'` no longer aborts a project's Rakefile when the project doesn't have `ndr_dev_support` or `rubocop`. It skips those tasks with a warning. `audit:gems` uses `rainbow` instead of the undeclared `highline`.
- **Rake tasks:** `rake audit:gems` reads each gem's name, version and platform from the gem itself rather than its filename, so native gems such as `x86_64-linux-musl` ones are checked against the right release, and unusual filenames no longer crash it.
- **GitHub Audit:** `audit_github` no longer crashes on GitHub remotes without a `.git` suffix. It also reads SSH remotes, and with `--all` or `--name` it no longer needs this checkout to have a GitHub remote.
- **Decision Records:** the generated `docs/way_of_working/decision-records.md` links "Way of Working CLI" to the gem's usage docs. It linked to `docs/cli.md`, which isn't generated.
- **GitHub Audit:** a GitHub API error while auditing a repo (e.g. a 403) fails that repo and the audit continues, instead of aborting the whole run. Hitting the rate limit stops the audit with a clear message. Each file is fetched once per rule, which cuts API calls.

- **Changelog:** the generated `### Change` heading is now `### Changed`, as Keep a Changelog specifies.

- **Changelog:** `way_of_working init changelog` no longer crashes with "Tag versions are not incremental over time" when a release candidate and its release share a commit, or a backported patch was tagged after a newer version. Releases are now ordered by version, not tag date, and pre-release tags (e.g. `v1.0.0-rc.1`) are left out.

### Security

- **Rake tasks:** `rake audit:gems` no longer passes `git config user.name` or the gem path through a shell, so a crafted name can't run commands. It also records a single commit SHA as the release, and it fails if `audit:safe` fails.
- **Rake tasks:** `way_of_working/tasks` loads `audit_gems.rake` from its own path, not `$LOAD_PATH`, so another gem can't replace it.
- **Rake tasks:** `rake audit:gems` now fails when it can't verify a gem, e.g. one that isn't on rubygems.org, can't be read, or can't be looked up because of a network error. Before, it printed a warning and still exited 0.
- **GitHub Audit:** the MADR, Inclusive Language and Semantic Versioning rules now require their template files to match exactly. Before, a repo passed if the template appeared anywhere in the file, so content such as an extra workflow job could be added around it. Repos that changed these files will now fail until they rerun the feature's `init`.
- **GitHub Audit:** `audit_github` fails when its filters match no repository or rule, instead of reporting success without checking anything.
- **Inclusive Language:** the generated workflow runs a pinned `alex@11.0.1` instead of the latest release from npm, so a compromised alex release can't run in every repo that uses the feature. Its token can only read the repo's contents (was `read-all`), and checkout no longer leaves the token on disk while alex runs. `way_of_working exec inclusive_language` runs the same pinned version locally.
- **Inclusive Language:** the generated workflow now runs on pull requests, including from forks, and on pushes to `main`. Before, it ran only on pushes, so pull requests from forks were never checked. Existing repos will fail the GitHub audit rule until they rerun `way_of_working init inclusive_language`.
- **Inclusive Language:** the README badge is only added when the git remote is a github.com HTTPS or SSH URL with a valid owner and repo name, so a crafted remote can't write extra Markdown into the README.
- **Decision Records:** a decision record title can no longer write a file outside `docs/decisions` (e.g. a title containing `../`, or `/` as in "Use HTTP/2"), or call methods on the generator through Thor's `%method%` filename expansion.
- **Config:** an empty or relative `XDG_CONFIG_HOME` is now ignored, as the XDG spec requires. Before, the config file was read from and written to a path relative to the current directory, so a cloned repo could supply its own `way_of_working/config.yaml`, e.g. to set the code of conduct contact address.

## [2.2.0] - 2026-11-25

### Added

- **CLI:** added bash and zsh Tab completion of commands and options, including those from plugins. Enable it with `eval "$(way_of_working completion zsh)"` (or `bash`).
- **GitHub Audit:** added `--rule` and `--tag` to run (and `--fix`) only the named audit rules or rules with a given tag, e.g. `--rule versioning/semver` or `--tag cis_level1`, and `--list-rules` to list rule IDs and tags. Each result line now shows its rule ID, e.g. `Passed Semantic Versioning (versioning/semver)`. Plugins can give their rules shorter IDs by overriding `Rules::Base.rule_id`.
- **Config:** added `way_of_working config get`/`set` for persisting values (e.g. the Code of Conduct contact method) in `~/.config/way_of_working/config.yaml`, namespaced by dotted feature keys. `--contact-method` now falls back to the stored value and offers to remember a newly-provided one.
- **Inclusive Language:** `way_of_working init inclusive_language` now adds its GitHub Actions status badge to the README badge panel (created by `init readme_badge`) when the project has a GitHub remote.

### Changed

- **Audit:** built-in GitHub audit rules can now use `--fix` to open a pull request fixing a failing rule, instead of only reporting it. Fixing works by cloning the repository into a scratch directory, re-running the relevant feature's `init` generator there, and committing whatever it wrote/changed onto a `way-of-working/fix/*` branch (re-running the fix is safe — an existing open pull request is left alone rather than duplicated). Inclusive Language is the first built-in rule wired up this way. Keep a Changelog can only be fixed when run against a local checkout of the repository being audited (even under `--all`, since that may include the repo you're sitting in), because generating its content needs the repository's full git history, which its files alone don't provide — otherwise the rule's error tells you to run `way_of_working init changelog` locally instead.
- **Inclusive Language:** the GitHub audit rule now checks that the workflow, `.alexignore`, `.alexrc` and documentation files match the templates, instead of only checking for a workflow named "Inclusive Language".
- **Code of Conduct:** upgraded Contributor Covenant 2.1 → 3 in place; `code_of_conduct/contributor_covenant` now generates v3 and v2.1 is no longer available. The GitHub audit rule now fails repos still on an older version.

### Fixed

- **README Badge:** rerunning `way_of_working init readme_badge` after the badge version or name changes (e.g. after upgrading the gem) now updates the existing badge instead of adding another badge holder to the README.
- **Audit:** built-in GitHub audit rules are no longer loaded inside `rescue LoadError`, so a rule that fails to load (e.g. a missing dependency) now raises instead of silently disappearing from the audit. `base64` is now a declared dependency.
- **CLI:** errors such as an unknown command now exit with status 1 instead of 0, and no longer print a Thor deprecation warning. Scripts that relied on a 0 exit status after an error will now see the failure.
- **CLI:** every command now starts about 0.2s faster: Octokit and the full set of ActiveSupport core extensions are loaded only when the GitHub audit runs, not whenever `way_of_working` is required.
- **Gem:** the gemspec homepage now points to the README on GitHub instead of the HDI-specific GitHub Pages site.
- **CLI:** `--help` now lists the options of generator commands, e.g. `way_of_working exec audit_github --help` shows `--all`, `--fix`, `--name`, `--public` and `--topic`.
- **Zeitwerk:** eager loading (e.g. a Rails app in production) no longer enables the opt-in built-in features or registers their GitHub audit rules; they now load only when explicitly required.

## [2.1.0] - 2026-06-08

### Added

- **Audit:** bundled the GitHub audit feature into this gem. It is opt in and replaces the separate `way_of_working-audit-github` plugin gem.
- **Changelog:** bundled the Keep a Changelog feature into this gem. It is opt in and replaces the separate `way_of_working-changelog-keepachangelog` plugin gem.
- **Code of Conduct:** bundled the Contributor Covenant feature into this gem. It is opt in and replaces the separate `way_of_working-code_of_conduct-contributor_covenant` plugin gem.
- **Decision Records:** bundled the MADR feature into this gem. It is opt in and replaces the separate `way_of_working-decision_record-madr` plugin gem.
- **Inclusive Language:** bundled the alex feature into this gem. It is opt in and replaces the separate `way_of_working-inclusive_language-alex` plugin gem.
- **Pull Request Template:** bundled the HDI feature into this gem. It is opt in and replaces the separate `way_of_working-pull_request_template-hdi` plugin gem.
- **Versioning:** bundled the Semantic Versioning feature into this gem. It is opt in and replaces the separate `way_of_working-versioning-semver` plugin gem.
- **Versioning:** documented the versioning policy in [ADR-0001](docs/decisions/0001-version-the-gem-interface-not-generated-content.md) and `CONTRIBUTING.md` — SemVer governs the gem's interface, not generated content; standard refreshes are minor, and drastic upgrades ship as additive variants.

## [2.0.1] - 2025-01-17

### Removed

- Removed completely unused test resource file

### Fixed

- Corrected the badge rule brittle loading and signature
- Resolved YAML linting issues

## [2.0.0] - 2024-10-24

### Added

- Added a panel for README badges and a Way of Working badge
- Added a plugin system for new functionality

### Removed

- Moved MADR Decision Records to a separate plugin
- Moved Contributor Covenant Code of Conduct to a separate plugin
- Moved MegaLinter to a separate plugin
- Moved Keep a Changelog to a separate plugin
- Removed GitHub Pages

### Security

- Addressed known dependabot vulnerabilities

### Fixed

- A Changelog can now be created in project that hasn't been initialised as a git repository
- Fixed the way active_support is used in this (non-rails) project

## [1.0.0] - 2023-02-17

### Added

- Added Markdown Any Decision Records (MADR) with generator commands
- Added Contributor Covenant Code of Conduct with generator command
- Added MegaLinter for linting common file formats with generator command and rake task
- Added Keep a Changelog with generator command
- Added GitHub Pages documentation site

### Changed

- Switched from a Rails Engine to (nearly) vanilla Thor, to support non-rails projects
- Switched to a cached copy of the Code of Conduct

### Fixed

- Corrected use of relative paths in the rubocop config file

[unreleased]: https://github.com/HealthDataInsight/way_of_working/compare/v2.2.0...HEAD
[2.2.0]: https://github.com/HealthDataInsight/way_of_working/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/HealthDataInsight/way_of_working/compare/v2.0.1...v2.1.0
[2.0.1]: https://github.com/HealthDataInsight/way_of_working/compare/v2.0.0...v2.0.1
[2.0.0]: https://github.com/HealthDataInsight/way_of_working/compare/v1.0.0...v2.0.0
[1.0.0]: https://github.com/HealthDataInsight/way_of_working/releases/tag/v1.0.0
