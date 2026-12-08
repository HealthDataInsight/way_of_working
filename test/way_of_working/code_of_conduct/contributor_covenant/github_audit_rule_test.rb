# frozen_string_literal: true

require 'test_helper'
require 'way_of_working/code_of_conduct/contributor_covenant/github_audit_rule'

module WayOfWorking
  module CodeOfConduct
    module ContributorCovenant
      # Registration is covered by test/way_of_working/github_audit_rules_test.rb.
      class GithubAuditRuleTest < Minitest::Test
        def test_accepts_v3_headings_only
          assert_equal :failed, audit_status('# Contributor Covenant Code of Conduct')
          assert_equal :passed, audit_status('# Contributor Covenant 3.0 Code of Conduct')
          assert_equal :failed, audit_status('# Some Other Code of Conduct')
        end

        def test_the_rule_is_fixable_via_a_pull_request
          rule = GithubAuditRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)

          assert rule.fixable?
          assert_equal :pr, rule.fix_kind
        end

        def test_fix_file_contents_delegates_to_the_init_generator
          rule = GithubAuditRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)
          rule.expects(:run_init_generator).with(Generators::Init).returns('CODE_OF_CONDUCT.md' => 'content')

          assert_equal({ 'CODE_OF_CONDUCT.md' => 'content' }, rule.send(:fix_file_contents))
        end

        private

        def audit_status(heading)
          client = mock
          client.stubs(:contents).returns(stub(content: Base64.encode64("#{heading}\n\nText\n")))
          GithubAuditRule.new(client, 'rule', stub(full_name: 'org/repo'), nil).status
        end
      end
    end
  end
end
