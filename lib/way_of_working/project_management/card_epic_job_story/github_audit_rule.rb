# frozen_string_literal: true

require 'way_of_working/audit/github/rules/base'

module WayOfWorking
  module ProjectManagement
    # The namespace for this plugin
    module CardEpicJobStory
      # This rule checks the repo has the issue templates and project management documentation verbatim,
      # and the labels the issue templates apply. With --fix it creates any missing labels.
      class GithubAuditRule < ::WayOfWorking::Audit::Github::Rules::Base
        SOURCE_FILES = %w[
          .github/ISSUE_TEMPLATE/epic.md
          .github/ISSUE_TEMPLATE/job-story.md
          docs/way_of_working/project-management.md
        ].freeze

        # GitHub silently skips a template's labels if they don't exist in the repo
        LABELS = {
          'epic' => { color: '3e4b9e', description: 'A large body of work, broken down into Job Stories' },
          'job-story' => { color: '0e8a16', description: 'A change or new feature, described as a Job Story' }
        }.freeze

        source_root WayOfWorking.root.join('lib', 'way_of_working', 'project_management', 'card_epic_job_story',
                                           'templates')

        def validate
          SOURCE_FILES.each do |path|
            @errors << "#{path} is missing or does not match the template" unless repo_file_matches_source_file?(path)
          end

          LABELS.each_key do |name|
            next if label?(name)

            fix ? create_label(name) : @errors << "#{name} label is missing"
          end
        end

        private

        def label?(name)
          @client.label(@repo_name, name)
          true
        rescue Octokit::NotFound
          false
        end

        def create_label(name)
          $stdout.puts "Applying fix: Creating the #{name} label on #{@repo_name}"
          @client.add_label(@repo_name, name, LABELS[name][:color], description: LABELS[name][:description])
        rescue Octokit::Error => e
          @errors << "Failed to create the #{name} label: #{e.message}"
        end
      end

      ::WayOfWorking::Audit::Github::Rules::Registry.register(
        GithubAuditRule, 'Project management with Project Cards, Epics and Job Stories'
      )
    end
  end
end
