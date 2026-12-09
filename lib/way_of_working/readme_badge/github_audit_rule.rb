# frozen_string_literal: true

require 'way_of_working/audit/github/rules/base'

module WayOfWorking
  # Namespace for the "internal" ReadmeBadge rule
  module ReadmeBadge
    # This rule checks for a README and Way of Working badge.
    class GithubAuditRule < ::WayOfWorking::Audit::Github::Rules::Base
      def validate
        @errors << 'No README' if readme_content.nil?
        @errors << 'No Way of Working README Badge' unless readme_way_of_working_badge?
      end

      def fixable?
        true
      end

      def fix_kind
        :pr
      end

      private

      def readme_way_of_working_badge?
        readme_content.include?('Way of Working Badge](https://img.shields.io/badge/')
      end

      # If there's no README at all, this scaffolds a default one from the gem's template
      # (Generators::Init#create_template_readme_if_missing) alongside inserting the badge —
      # reviewed like any other :pr fix before it merges.
      def fix_file_contents
        run_init_generator(Generators::Init)
      end
    end

    ::WayOfWorking::Audit::Github::Rules::Registry.register(GithubAuditRule,
                                                            'Project README and Way of Working badge')
  end
end
