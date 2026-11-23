# frozen_string_literal: true

require 'test_helper'
require 'way_of_working/inclusive_language/alex/github_audit_rule'

module WayOfWorking
  module InclusiveLanguage
    module Alex
      class GithubAuditRuleTest < Minitest::Test
        # The rule registers itself with the (now built-in) GitHub audit registry at
        # load time — only once for the whole process. Re-register it before each test
        # (registration is idempotent) so an earlier test's teardown can't leave a later
        # test seeing it as unregistered, then unregister it afterwards so the shared
        # registry doesn't leak into other test files.
        def setup
          ::WayOfWorking::Audit::Github::Rules::Registry.register(
            GithubAuditRule, 'Inclusive Language GitHub Action and README badge'
          )
        end

        def teardown
          ::WayOfWorking::Audit::Github::Rules::Registry.rules&.delete_if { |_, klass| klass == GithubAuditRule }
        end

        def test_the_rule_is_registered
          assert ::WayOfWorking::Audit::Github::Rules::Registry.rules.values.include?(GithubAuditRule)
          assert_equal [:way_of_working], GithubAuditRule.tags
        end

        def test_the_rule_is_fixable_via_a_pull_request
          rule = GithubAuditRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)

          assert rule.fixable?
          assert_equal :pr, rule.fix_kind
        end

        def test_fix_file_contents_delegates_to_the_init_generator
          rule = GithubAuditRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)
          rule.expects(:run_init_generator).with(Generators::Init).returns('.alexrc' => 'content')

          assert_equal({ '.alexrc' => 'content' }, rule.send(:fix_file_contents))
        end
      end
    end
  end
end
