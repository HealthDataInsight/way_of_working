# frozen_string_literal: true

require 'test_helper'
require 'way_of_working/readme_badge/github_audit_rule'
require 'way_of_working/audit/github/rules/fixable_via_init_generator_test'

module WayOfWorking
  module ReadmeBadge
    # Registration is covered by test/way_of_working/github_audit_rules_test.rb.
    class GithubAuditRuleTest < Minitest::Test
      include Audit::Github::Rules::FixableViaInitGeneratorTest

      test_fix_via_init_generator rule_class: GithubAuditRule, generator: Generators::Init, path: 'README.md'
    end
  end
end
