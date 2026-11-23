# frozen_string_literal: true

require 'test_helper'
require 'way_of_working/changelog/keepachangelog/github_audit_rule'

module WayOfWorking
  module Changelog
    module Keepachangelog
      class GithubAuditRuleTest < Minitest::Test
        # The rule registers itself with the (now built-in) GitHub audit registry at
        # load time — only once for the whole process. Re-register it before each test
        # (registration is idempotent) so an earlier test's teardown can't leave a later
        # test seeing it as unregistered, then unregister it afterwards so the shared
        # registry doesn't leak into other test files.
        def setup
          ::WayOfWorking::Audit::Github::Rules::Registry.register(GithubAuditRule, 'Keep a Changelog CHANGELOG.md')
        end

        def teardown
          ::WayOfWorking::Audit::Github::Rules::Registry.rules&.delete_if { |_, klass| klass == GithubAuditRule }
        end

        def test_the_rule_is_registered
          assert ::WayOfWorking::Audit::Github::Rules::Registry.rules.values.include?(GithubAuditRule)
          assert_equal [:way_of_working], GithubAuditRule.tags
        end

        def test_the_rule_is_fixable_when_run_against_the_local_checkout
          ::Git.stubs(:open).with('.').returns(stub(remotes: [stub(url: 'https://github.com/org/repo.git')]))
          repo = stub(full_name: 'org/repo')
          rule = GithubAuditRule.new(mock, 'Keep a Changelog CHANGELOG.md', repo, mock)

          assert rule.fixable?
          assert_equal :pr, rule.fix_kind
        end

        def test_the_rule_is_not_fixable_when_not_run_against_the_local_checkout
          ::Git.stubs(:open).with('.').returns(stub(remotes: [stub(url: 'https://github.com/org/other.git')]))
          client = mock
          client.stubs(:contents).with('org/repo', path: 'CHANGELOG.md').raises(Octokit::NotFound)
          repo = stub(full_name: 'org/repo')
          rule = GithubAuditRule.new(client, 'Keep a Changelog CHANGELOG.md', repo, mock, true)

          refute rule.fixable?
          assert_equal [:unsupported, rule.send(:unsupported_reason)], rule.fix!
          assert_match(/full clone/, rule.send(:unsupported_reason))
        end

        def test_fix_file_contents_delegates_to_the_local_init_generator
          repo = stub(full_name: 'org/repo')
          rule = GithubAuditRule.new(mock, 'Keep a Changelog CHANGELOG.md', repo, mock)
          rule.expects(:run_init_generator_locally).with(Generators::Init).returns('CHANGELOG.md' => 'content')

          assert_equal({ 'CHANGELOG.md' => 'content' }, rule.send(:fix_file_contents))
        end
      end
    end
  end
end
