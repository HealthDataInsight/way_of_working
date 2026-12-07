# frozen_string_literal: true

require 'test_helper'

module WayOfWorking
  module ProjectManagement
    module CardEpicJobStory
      module Generators
        # This class tests the ProjectManagement::CardEpicJobStory::Init Thor Group (generator)
        class InitTest < Rails::Generators::TestCase
          tests WayOfWorking::ProjectManagement::CardEpicJobStory::Generators::Init
          destination WayOfWorking.root.join('tmp/generators')
          setup :prepare_destination

          test 'generator runs without errors' do
            assert_nothing_raised do
              run_generator
            end
          end

          test 'files are created and revoked' do
            run_generator

            assert_file '.github/ISSUE_TEMPLATE/epic.md'
            assert_file '.github/ISSUE_TEMPLATE/job-story.md'
            assert_file 'docs/way_of_working/project-management.md'

            run_generator [], behavior: :revoke

            assert_no_file '.github/ISSUE_TEMPLATE/epic.md'
            assert_no_file '.github/ISSUE_TEMPLATE/job-story.md'
            assert_no_file 'docs/way_of_working/project-management.md'
          end
        end
      end
    end
  end
end
