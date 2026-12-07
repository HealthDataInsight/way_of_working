# frozen_string_literal: true

require 'way_of_working/audit/github/rules/base'

module WayOfWorking
  module ProjectManagement
    # The namespace for this plugin
    module CardEpicJobStory
      # This rule checks the repo has the issue templates and project management documentation verbatim.
      class GithubAuditRule < ::WayOfWorking::Audit::Github::Rules::Base
        SOURCE_FILES = %w[
          .github/ISSUE_TEMPLATE/epic.md
          .github/ISSUE_TEMPLATE/job-story.md
          docs/way_of_working/project-management.md
        ].freeze

        source_root WayOfWorking.root.join('lib', 'way_of_working', 'project_management', 'card_epic_job_story',
                                           'templates')

        def validate
          SOURCE_FILES.each do |path|
            @errors << "#{path} is missing or does not match the template" unless repo_file_matches_source_file?(path)
          end
        end
      end

      ::WayOfWorking::Audit::Github::Rules::Registry.register(
        GithubAuditRule, 'Project management with Project Cards, Epics and Job Stories'
      )
    end
  end
end
