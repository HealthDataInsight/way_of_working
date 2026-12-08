# frozen_string_literal: true

require_relative 'card_epic_job_story/generators/init'

# Register the GitHub audit rule (the registry is bundled with this gem)
require_relative 'card_epic_job_story/github_audit_rule'

module WayOfWorking
  module ProjectManagement
    module CardEpicJobStory
      class Error < StandardError; end
    end
  end

  module SubCommands
    # This reopens the "way_of_working init" sub command
    class Init
      register(ProjectManagement::CardEpicJobStory::Generators::Init, 'project_management', 'project_management',
               <<~LONGDESC)
                 Description:
                     This generator adds Epic and Job Story issue templates and project management documentation to your project

                 Example:
                     way_of_working init project_management

                     This will create:
                         .github/ISSUE_TEMPLATE/epic.md
                         .github/ISSUE_TEMPLATE/job-story.md
                         docs/way_of_working/project-management.md
               LONGDESC
    end
  end
end
