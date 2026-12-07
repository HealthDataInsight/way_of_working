# frozen_string_literal: true

module WayOfWorking
  module ProjectManagement
    module CardEpicJobStory
      module Generators
        # This generator adds the Epic and Job Story issue templates and project management documentation
        class Init < Thor::Group
          include Thor::Actions

          source_root WayOfWorking.root.join('lib', 'way_of_working', 'project_management', 'card_epic_job_story',
                                             'templates')

          def copy_epic_issue_template
            copy_file '.github/ISSUE_TEMPLATE/epic.md'
          end

          def copy_job_story_issue_template
            copy_file '.github/ISSUE_TEMPLATE/job-story.md'
          end

          def copy_way_of_working_file
            copy_file 'docs/way_of_working/project-management.md'
          end
        end
      end
    end
  end
end
