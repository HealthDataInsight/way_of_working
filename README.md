# Way of Working

<!-- Way of Working: Main Badge Holder Start -->
![Way of Working Badge](https://img.shields.io/badge/Way_of_Working-v2.3.0-%238169e3?labelColor=black)
<!-- Way of Working: Additional Badge Holder Start -->
<!-- Way of Working: Badge Holder End -->

[![Gem Version](https://badge.fury.io/rb/way_of_working.svg)](https://badge.fury.io/rb/way_of_working)
<br />
[![MegaLinter](https://github.com/HealthDataInsight/way_of_working/workflows/MegaLinter/badge.svg?branch=main)](https://github.com/HealthDataInsight/way_of_working/actions?query=workflow%3AMegaLinter+branch%3Amain)
[![Inclusive Language](https://github.com/HealthDataInsight/way_of_working/actions/workflows/inclusive-language.yml/badge.svg)](https://github.com/HealthDataInsight/way_of_working/actions/workflows/inclusive-language.yml)

## Introduction

This tool underpins the Way of Working framework, used to describe a consistent, high-quality approach to Software Engineering. It is intended as an opinionated approach supporting rapid development, across numerous projects, by a fungible workforce who can swap between assignments with the minimum friction.

It consists of a command line tool that uses a modular, plugin-based system to gain functionality, allowing for organisations to pick and choose different solutions for the same feature.
Organisations can create their own gem which defines the specific plugin dependencies which form their way of working. See the [Way of Working for HDI](https://github.com/HealthDataInsight/way_of_working-for-hdi) as an example.

There are subcommands that plugins hook into which enable them to add GitHub actions, configuration and other files to a project and GitHub pages outlining the tooling choice and thinking behind it.

Below is a list of plugins that have been implemented so far:

| Feature               | Plugin                                            | Description                                                                                                                                                         |
|-----------------------|---------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Audit                 | Built-in (audit/github)                           | A framework for rules to check for incorrect content and configuration of GitHub repos — bundled, opt in by `require` (see [Built-in Features](#built-in-features)) |
| Changelog             | Built-in (changelog/keepachangelog)               | Implements [keepachangelog v1.1] — bundled, opt in by `require` (see [Built-in Features](#built-in-features))                                                       |
| Code Linting          | [code_linting-hdi]                                | Implements a combination of [MegaLinter] and [RuboCop] built on NDRS standards                                                                                      |
| Code of Conduct       | Built-in (code_of_conduct/contributor_covenant)   | Implements [Contributor Covenant v3] — bundled, opt in by `require` (see [Built-in Features](#built-in-features))                                                   |
| Decision Records      | Built-in (decision_record/madr)                   | Implements [MADR v3] — bundled, opt in by `require` (see [Built-in Features](#built-in-features))                                                                   |
| Inclusive Language    | Built-in (inclusive_language/alex)                | Implements [alex] — bundled, opt in by `require` (see [Built-in Features](#built-in-features))                                                                      |
| Project Management    | Built-in (project_management/card_epic_job_story) | Implements Epic and [Job Story] GitHub issue templates — bundled, opt in by `require` (see [Built-in Features](#built-in-features))                                 |
| Pull Request Template | Built-in (pull_request_template/hdi)              | Implements a bespoke PR template — bundled, opt in by `require` (see [Built-in Features](#built-in-features))                                                       |
| README Badge          | Built-in (readme_badge)                           | Adds a README badge panel and a Way of Working badge — bundled and always loaded, no `require` needed (see [README Badge](#readme-badge))                           |
| Versioning            | Built-in (versioning/semver)                      | Implements [Semantic Versioning v2.0.0] — bundled, opt in by `require` (see [Built-in Features](#built-in-features))                                                |

Some features are **Built-in** — they ship inside this gem and are enabled by requiring them (see [Built-in Features](#built-in-features)); the others are separate plugin gems that you add as dependencies.

The standard versions cited above (Contributor Covenant v3, MADR v3, and so on) describe the content a feature generates, not the gem's interface. They advance through **minor** releases — see [Versioning Policy](#versioning-policy).

## Installation

Install the gem and add to the application's Gemfile by executing:

```bash
bundle add way_of_working
```

If bundler is not being used to manage dependencies, install the gem by executing:

```bash
gem install way_of_working
```

## Usage

### Initialise All Components

To add all the Way of Working components to your project, run:

```bash
way_of_working init all --contact-method [CONTACT METHOD]
```

You will need to provide the Code of Conduct `[CONTACT METHOD]`, usually an email address, for community leaders to receive reports of unacceptable behavior. Once you've provided it, you'll be offered the chance to remember it (see [Config](#config)) so you don't need to pass it again next time.

### Config

Some options, like the Code of Conduct `--contact-method`, are more about you or your organisation than about the specific project you're running the command in. Rather than typing them in every time, `way_of_working` can remember them in `~/.config/way_of_working/config.yaml` (or `$XDG_CONFIG_HOME/way_of_working/config.yaml`):

```bash
# Store a value once
way_of_working config set code_of_conduct.contact_method conduct@example.org

# Read it back
way_of_working config get code_of_conduct.contact_method
```

Keys are dotted paths namespaced by feature (`code_of_conduct.contact_method`), so unrelated features — a future security contact, say — can store their own values (`security.contact_method`) without clashing.
When a feature that supports this looks for an option and it isn't passed on the command line, it falls back to the stored value; if you pass the option explicitly and it's new or different, you'll be asked whether to remember it for next time.

### README Badge

The README badge panel is a set of HTML comments at the top of your README that other generators find and add their badges to. It also shows a Way of Working badge with the version of the way of working your project has adopted. This feature is always loaded, so no `require` is needed:

```bash
# Add the badge panel, Way of Working badge and documentation to your project
way_of_working init readme_badge
```

Re-running it after upgrading updates the Way of Working badge to the new version. Features such as [Inclusive Language](#inclusive-language) add their own badges to the panel when you initialise them.

### Built-in Features

Some features are bundled with this gem rather than shipped as separate plugins. These built-in features are **opt in**: enable one by requiring it wherever you load Way of Working — for example in your organisation's Way of Working gem, or in your project's `Rakefile`.

#### Audit

Auditing your GitHub repositories against a consistent set of rules catches missing or misconfigured files and repository settings across an organisation, keeping projects aligned with your way of working. Many of the other built-in features register their own rules to check that they have been adopted properly.

This feature provides a registry and auditing tool for GitHub repositories; rules can check for both missing/incorrect files and mis-configuration of the repository itself. Enable it by requiring it:

```ruby
require 'way_of_working/audit/github'
```

The audit needs two environment variables:

- `GITHUB_ORGANISATION`: the name of your organisation being scanned (as used in the GitHub URL)
- `GITHUB_TOKEN`: a PAT token with sufficient permission to access repositories and their configuration

Once required, a subcommand becomes available. By default it runs only against repositories configured as git remotes in your current project:

```bash
# Audit this project's GitHub repositories
way_of_working exec audit_github
```

Flags let you widen or narrow the scope:

```bash
# Audit every repository in the organisation
way_of_working exec audit_github --all

# Filter to repositories carrying a topic
way_of_working exec audit_github --all --topic way-of-working

# Audit one or more repositories by name (implies the whole organisation)
way_of_working exec audit_github --name structured_store other_repo

# Audit only public repositories
way_of_working exec audit_github --all --public

# Attempt to automatically fix issues where rules support it
way_of_working exec audit_github --fix

# List the rule IDs and tags, then audit (and fix) only some of them
way_of_working exec audit_github --list-rules
way_of_working exec audit_github --rule versioning/semver changelog/keepachangelog --fix
way_of_working exec audit_github --tag cis_level1 --fix
```

#### Changelog

Keeping a curated, human-readable changelog helps users and contributors quickly see what has changed between releases without trawling through the commit history.

This feature uses [Keep a Changelog v1.1][keepachangelog v1.1] to generate a `CHANGELOG.md`, seeding it with sections derived from your git tags and commit messages where possible. Enable it by requiring it:

```ruby
require 'way_of_working/changelog/keepachangelog'
```

Once required, a subcommand becomes available:

```bash
# Add a Keep a Changelog CHANGELOG.md and documentation to your project
way_of_working init changelog
```

#### Code of Conduct

A code of conduct sets clear expectations for acceptable behaviour within a community or project, helping to create a safer, more welcoming and inclusive environment and giving maintainers a basis for addressing inappropriate behaviour.

This feature installs the [Contributor Covenant v3] code of conduct along with its accompanying documentation. Enable it by requiring it:

```ruby
require 'way_of_working/code_of_conduct/contributor_covenant'
```

Previous Contributor Covenant versions (e.g. v2.1) are no longer generated; re-running the generator replaces them with v3.

Once required, a subcommand becomes available:

```bash
# Add the Contributor Covenant code of conduct and documentation to your project
way_of_working init code_of_conduct --contact-method [CONTACT METHOD]
```

You will need to provide a `[CONTACT METHOD]`, usually an email address, for community leaders to receive reports of unacceptable behavior — or store one under `code_of_conduct.contact_method` (see [Config](#config)) so you don't need to pass it every time.

#### Decision Records

Recording the context and reasoning behind significant decisions helps current and future contributors understand why a project is the way it is, avoids relitigating settled questions, and onboards newcomers faster.

This feature uses [Markdown Any Decision Records (MADR)][MADR v3] to capture decisions as version-controlled Markdown alongside your code. Enable it by requiring it:

```ruby
require 'way_of_working/decision_record/madr'
```

Once required, two subcommands become available:

```bash
# Add the decision records index, template and first record to your project
way_of_working init decision_record

# Create a new decision record
way_of_working new decision_record "Title of the decision"
```

#### Inclusive Language

Using insensitive and inconsiderate language can cause harm to others, create barriers to communication, and damage relationships. It can make people feel excluded, disrespected, and devalued, and may perpetuate negative stereotypes and biases.

This feature uses [alex] for automated testing of inclusive language, both at the command line and as a GitHub workflow. Enable it by requiring it:

```ruby
require 'way_of_working/inclusive_language/alex'
```

Once required, two subcommands become available:

```bash
# Add the alex config, .alexignore, GitHub Action and documentation to your project
way_of_working init inclusive_language

# Run the inclusive language checks
way_of_working exec inclusive_language
```

`exec inclusive_language` runs alex with `npx`, so it needs [Node.js](https://nodejs.org).

#### Project Management

Breaking work down consistently, from large Epics into small Job Stories, makes it easier to plan, estimate and track progress, and lets anyone pick up an issue and understand who it is for and why it matters.

This feature installs GitHub issue templates for Epics and [Job Stories][Job Story], along with documentation on the Project Card > Epic > Job Story hierarchy and the CARS responsibility assignment matrix. Enable it by requiring it:

```ruby
require 'way_of_working/project_management/card_epic_job_story'
```

Once required, a subcommand becomes available:

```bash
# Add the Epic and Job Story issue templates and documentation to your project
way_of_working init project_management
```

The templates apply `epic` and `job-story` labels, which GitHub ignores unless they already exist in the repository. The feature's [GitHub audit](#audit) rule checks for them, and `--fix` creates any that are missing:

```bash
way_of_working exec audit_github --rule project_management/card_epic_job_story --fix
```

#### Pull Request Template

A consistent pull request template standardises PR submissions, giving reviewers the context they need, improving review efficiency, and keeping a searchable project history.

This feature installs a bespoke HDI pull request template along with its accompanying guidelines documentation. Enable it by requiring it:

```ruby
require 'way_of_working/pull_request_template/hdi'
```

Once required, a subcommand becomes available:

```bash
# Add the pull request template and documentation to your project
way_of_working init pull_request_template
```

The guidelines link to `docs/way_of_working/code-of-conduct.md`, which the [Code of Conduct](#code-of-conduct) feature generates, so install that feature as well.

#### Versioning

A shared versioning standard makes software changes clear to communicate and releases predictable to manage across projects, so consumers can reason about compatibility at a glance.

This feature documents [Semantic Versioning v2.0.0] as the project's versioning standard. Enable it by requiring it:

```ruby
require 'way_of_working/versioning/semver'
```

Once required, a subcommand becomes available:

```bash
# Add the Semantic Versioning documentation to your project
way_of_working init versioning
```

### Help

More help on using the command line tool is found by using:

```bash
way_of_working help
```

### Shell Completion

Tab completion of commands and options is available for bash and zsh. Add the matching line to your shell's startup file:

```bash
# ~/.bashrc
eval "$(way_of_working completion bash)"

# ~/.zshrc (after compinit)
eval "$(way_of_working completion zsh)"
```

Completions come from the installed commands each time you press Tab, so commands added by plugins appear without regenerating anything.

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `bundle exec rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.
This RubyGem was created using `bundle gem --exe way_of_working`.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

When creating plugins, the convention is to create them within the WayOfWorking and feature namespaces. E.g. the [code_linting-hdi] plugin is the gem `way_of_working-code_linting-hdi`, defines its generators under `WayOfWorking::CodeLinting::Hdi`, and is loaded automatically from `lib/way_of_working/code_linting/hdi/plugin.rb` (the gem name with `-` replaced by `/`).

Loading `way_of_working` loads the `plugin.rb` of **every** installed gem whose name starts with `way_of_working-`, with no allowlist:

- **With Bundler** (`bundle exec`, or a project's Rakefile), only gems in the bundle are seen. That includes plugins that other plugins depend on, which is how an organisation gem such as [way_of_working-for-hdi] brings in its plugins.
- **Without Bundler** (`gem install way_of_working`), every `way_of_working-*` gem installed on the machine runs whenever you use the CLI, including when `exec audit_github` holds your `GITHUB_TOKEN`. Only install `way_of_working-*` gems you trust.

A plugin that fails to load is skipped with a warning rather than stopping `way_of_working` loading.

### Versioning Policy

This project follows [Semantic Versioning][Semantic Versioning v2.0.0], but SemVer governs the gem's **public interface** — the CLI commands and their options (including GitHub audit rule IDs), the require paths of built-in features, and the plugin registration API (including `Rules::Base.rule_id`) — not the content of the artefacts its generators emit.

Consequently:

- Refreshing the standard a feature embeds (e.g. a new Contributor Covenant or MADR version) is **new behaviour → MINOR**.
- A bug fix in generation is **PATCH**.
- **MAJOR** is reserved for breaking the interface above (renaming or removing a command or option, moving a require path, or changing the plugin API).

For a standard update drastic enough to surprise existing users, we add a **new variant** under the feature's `category/variant` namespace rather than mutating the existing one, so both coexist and consumers opt in by require path. This keeps the change additive (MINOR) and leaves existing users untouched.

See [ADR-0001](docs/decisions/0001-version-the-gem-interface-not-generated-content.md) for the full rationale and [`CONTRIBUTING.md`](CONTRIBUTING.md) for the version-bump checklist.

## Contributing

Bug reports and pull requests are welcome on GitHub at <https://github.com/HealthDataInsight/way_of_working>. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/HealthDataInsight/way_of_working/blob/main/CODE_OF_CONDUCT.md).

See [`CONTRIBUTING.md`](CONTRIBUTING.md) for development setup, the versioning policy and the release process.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

[alex]:https://alexjs.com
[Contributor Covenant v3]: https://www.contributor-covenant.org/version/3/0/code_of_conduct/
[keepachangelog v1.1]: https://keepachangelog.com/en/1.1.0/
[Job Story]: https://www.intercom.com/blog/using-job-stories-design-features-ui-ux/
[MADR v3]: https://adr.github.io/madr/
[MegaLinter]: https://megalinter.io/
[RuboCop]: https://rubocop.org
[Semantic Versioning v2.0.0]: https://semver.org/spec/v2.0.0.html
[code_linting-hdi]: https://github.com/HealthDataInsight/way_of_working-code_linting-hdi
[way_of_working-for-hdi]: https://github.com/HealthDataInsight/way_of_working-for-hdi
