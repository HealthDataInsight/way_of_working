# frozen_string_literal: true

require 'test_helper'
require 'way_of_working/pull_request_template/hdi/github_audit_rule'

module WayOfWorking
  module PullRequestTemplate
    module Hdi
      # Registration is covered by test/way_of_working/github_audit_rules_test.rb.
      class GithubAuditRuleTest < Minitest::Test
        def test_the_rule_is_fixable_via_a_pull_request
          rule = GithubAuditRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)

          assert rule.fixable?
          assert_equal :pr, rule.fix_kind
        end

        def test_fix_file_contents_delegates_to_the_init_generator
          rule = GithubAuditRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)
          rule.expects(:run_init_generator).with(Generators::Init).
            returns('.github/pull_request_template.md' => 'content')

          assert_equal({ '.github/pull_request_template.md' => 'content' }, rule.send(:fix_file_contents))
        end
      end
    end
  end
end
