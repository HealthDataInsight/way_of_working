# frozen_string_literal: true

require 'way_of_working/audit/github/rules/base'

module WayOfWorking
  module Changelog
    # The namespace for this plugin
    module Keepachangelog
      # This rule checks for a Keep a Changelog CHANGELOG.md.
      class GithubAuditRule < ::WayOfWorking::Audit::Github::Rules::Base
        def validate
          @errors << 'No Keep a Changelog CHANGELOG.md found' unless keep_a_changelog_found?
        end

        # The changelog is generated from this repo's full git tag/commit history (see
        # Generators::Init, which reads it via `Git.open('.')`), so this can only be fixed
        # when the working directory is a full local checkout of the repo being audited —
        # a scratch clone wouldn't have that history, and --all may be auditing repos
        # other than (or as well as) the one the command was run from.
        def fixable?
          local_checkout?
        end

        def fix_kind
          :pr
        end

        def unsupported_reason
          'Run `way_of_working init changelog` locally against a full clone of this ' \
            'repository (it reads git tag history), then open a pull request with the result.'
        end

        private

        def fix_file_contents
          run_init_generator_locally(Generators::Init)
        end

        def keep_a_changelog_found?
          response = @client.contents(@repo_name, path: 'CHANGELOG.md')
          decoded_content = Base64.decode64(response.content)

          decoded_content.include?('Keep a Changelog')
        rescue Octokit::NotFound
          false
        end
      end

      ::WayOfWorking::Audit::Github::Rules::Registry.register(
        GithubAuditRule, 'Keep a Changelog CHANGELOG.md'
      )
    end
  end
end
