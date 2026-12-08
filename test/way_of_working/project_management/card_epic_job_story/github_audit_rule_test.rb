# frozen_string_literal: true

require 'test_helper'
require 'octokit'
require 'way_of_working/project_management/card_epic_job_story/github_audit_rule'

module WayOfWorking
  module ProjectManagement
    module CardEpicJobStory
      # Registration is covered by test/way_of_working/github_audit_rules_test.rb.
      class GithubAuditRuleTest < Minitest::Test
        def test_passes_when_files_match_templates_and_labels_exist
          rule = audit

          assert_equal :passed, rule.status, rule.errors
        end

        def test_fails_when_a_file_differs_or_is_missing
          rule = audit(files: { '.github/ISSUE_TEMPLATE/epic.md' => "# Epic\n",
                                '.github/ISSUE_TEMPLATE/job-story.md' => nil })

          assert_equal :failed, rule.status
          assert_equal ['.github/ISSUE_TEMPLATE/epic.md is missing or does not match the template',
                        '.github/ISSUE_TEMPLATE/job-story.md is missing or does not match the template'], rule.errors
        end

        def test_fails_when_a_label_is_missing
          rule = audit(labels: %w[epic])

          assert_equal :failed, rule.status
          assert_equal ['job-story label is missing'], rule.errors
        end

        def test_fix_creates_missing_labels
          rule = audit(labels: [], fix: true)
          @client.expects(:add_label).with('org/repo', 'epic', '3e4b9e', has_key(:description))
          @client.expects(:add_label).with('org/repo', 'job-story', '0e8a16', has_key(:description))

          assert_output(%r{Applying fix: Creating the epic label on org/repo}) do
            assert_equal :passed, rule.status, rule.errors
          end
        end

        def test_fix_reports_a_label_it_cannot_create
          rule = audit(labels: %w[epic], fix: true)
          @client.expects(:add_label).raises(Octokit::Forbidden)

          assert_output(/Applying fix/) { assert_equal :failed, rule.status }
          assert_match(/\AFailed to create the job-story label: /, rule.errors.sole)
        end

        private

        def audit(files: {}, labels: GithubAuditRule::LABELS.keys, fix: false)
          client = @client = mock
          GithubAuditRule::LABELS.each_key do |name|
            expectation = client.stubs(:label).with('org/repo', name)
            labels.include?(name) ? expectation.returns(stub) : expectation.raises(Octokit::NotFound)
          end

          rule = GithubAuditRule.new(client, 'rule', stub(full_name: 'org/repo'), nil, fix)
          GithubAuditRule::SOURCE_FILES.each do |path|
            content = files.fetch(path) { File.read(GithubAuditRule.source_root.join(path)) }
            rule.stubs(:repo_file_contents).with(path).returns(content)
          end
          rule
        end
      end
    end
  end
end
