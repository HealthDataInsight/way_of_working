# frozen_string_literal: true

require 'test_helper'

module WayOfWorking
  module Audit
    module Github
      class TestRule < Rules::Base
      end

      class PassingRule < Rules::Base
        def validate
          # No errors added — this rule always passes.
        end
      end

      class FailingRule < Rules::Base
        def validate
          @errors << 'boom'
        end
      end

      class FailingRuleWithReason < FailingRule
        def unsupported_reason
          'needs a local clone'
        end
      end

      class FixableApiRule < FailingRule
        def fixable?
          true
        end
      end

      class FixablePrRule < FailingRule
        def fixable?
          true
        end

        def fix_kind
          :pr
        end

        def fix_file_contents
          { 'foo.txt' => 'bar' }
        end
      end

      class RuleTest < Minitest::Test
        def test_tags
          # Test class method
          assert_equal [:way_of_working], TestRule.tags

          # Test instance method
          client = mock
          name = mock
          repo = stub(full_name: 'test')
          rulesets = mock
          test_rule = TestRule.new(client, name, repo, rulesets)
          assert_equal [:way_of_working], test_rule.tags
        end

        def test_initialize_without_fix_parameter
          client = mock
          name = mock
          repo = stub(full_name: 'test/repo')
          rulesets = mock

          test_rule = TestRule.new(client, name, repo, rulesets)

          assert_equal false, test_rule.fix
        end

        def test_initialize_with_fix_false
          client = mock
          name = mock
          repo = stub(full_name: 'test/repo')
          rulesets = mock

          test_rule = TestRule.new(client, name, repo, rulesets, false)

          assert_equal false, test_rule.fix
        end

        def test_initialize_with_fix_true
          client = mock
          name = mock
          repo = stub(full_name: 'test/repo')
          rulesets = mock

          test_rule = TestRule.new(client, name, repo, rulesets, true)

          assert_equal true, test_rule.fix
        end

        def test_fix_defaults_to_not_fixable
          assert_equal false, TestRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock).fixable?
          assert_equal :api, TestRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock).fix_kind
        end

        def test_fix_returns_skipped_when_fix_flag_is_false
          rule = FailingRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock, false)

          assert_equal :skipped, rule.fix!
        end

        def test_fix_returns_not_needed_when_rule_passed
          rule = PassingRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock, true)

          assert_equal :not_needed, rule.fix!
        end

        def test_fix_returns_unsupported_when_rule_is_not_fixable
          rule = FailingRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock, true)

          assert_equal :unsupported, rule.fix!
        end

        def test_fix_returns_unsupported_with_reason_when_given
          rule = FailingRuleWithReason.new(mock, 'rule', stub(full_name: 'org/repo'), mock, true)

          assert_equal [:unsupported, 'needs a local clone'], rule.fix!
        end

        def test_fix_raises_when_api_fix_not_implemented
          rule = FixableApiRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock, true)

          assert_raises(NotImplementedError) { rule.fix! }
        end

        def test_fix_returns_pr_already_open_when_one_exists
          client = mock
          client.stubs(:pull_requests).with('org/repo', head: 'org:way-of-working/fix/rule', state: 'open').
            returns([stub(html_url: 'https://github.com/org/repo/pull/1')])
          repo = stub(full_name: 'org/repo', default_branch: 'main')

          rule = FixablePrRule.new(client, 'rule', repo, mock, true)

          assert_equal :pr_already_open, rule.fix!
        end

        def test_fix_opens_a_pull_request_when_none_exists
          client = mock
          repo = stub(full_name: 'org/repo', default_branch: 'main')
          branch = 'way-of-working/fix/rule'

          client.stubs(:pull_requests).with('org/repo', head: "org:#{branch}", state: 'open').returns([])
          client.stubs(:ref).with('org/repo', 'heads/main').returns(stub(object: stub(sha: 'base-sha')))
          client.expects(:create_ref).with('org/repo', "heads/#{branch}", 'base-sha')
          client.stubs(:contents).with('org/repo', path: 'foo.txt', ref: branch).raises(Octokit::NotFound)
          client.expects(:create_contents).
            with('org/repo', 'foo.txt', 'Way of Working: fix rule', 'bar', branch: branch)
          client.expects(:create_pull_request).
            with('org/repo', 'main', branch, 'Way of Working: fix rule').
            returns(stub(html_url: 'https://github.com/org/repo/pull/2'))

          rule = FixablePrRule.new(client, 'rule', repo, mock, true)

          assert_equal [:pr_opened, 'https://github.com/org/repo/pull/2'], rule.fix!
        end

        def test_fix_updates_an_existing_file_on_the_fix_branch
          client = mock
          repo = stub(full_name: 'org/repo', default_branch: 'main')
          branch = 'way-of-working/fix/rule'

          client.stubs(:pull_requests).returns([])
          client.stubs(:ref).returns(stub(object: stub(sha: 'base-sha')))
          client.stubs(:create_ref)
          client.stubs(:contents).with('org/repo', path: 'foo.txt', ref: branch).returns(stub(sha: 'blob-sha'))
          client.expects(:update_contents).
            with('org/repo', 'foo.txt', 'Way of Working: fix rule', 'blob-sha', 'bar', branch: branch)
          client.stubs(:create_pull_request).returns(stub(html_url: 'https://github.com/org/repo/pull/3'))

          rule = FixablePrRule.new(client, 'rule', repo, mock, true)

          rule.fix!
        end

        def test_run_init_generator_returns_only_changed_files
          ::Git.stubs(:clone).with do |_url, destination, _options|
            File.write(File.join(destination, 'unchanged.txt'), 'same')
            true
          end

          generator_class = Class.new(Thor::Group) do
            include Thor::Actions

            def write_files
              create_file 'unchanged.txt', 'same'
              create_file 'added.txt', 'added'
            end
          end

          client = mock
          client.stubs(:access_token).returns('token')
          repo = stub(full_name: 'org/repo', default_branch: 'main')
          rule = TestRule.new(client, 'rule', repo, mock)

          result = rule.send(:run_init_generator, generator_class)

          assert_equal({ 'added.txt' => 'added' }, result)
        end

        def test_run_init_generator_locally_runs_against_the_working_directory
          generator_class = Class.new(Thor::Group) do
            include Thor::Actions

            def write_files
              create_file 'unchanged.txt', 'same'
              create_file 'added.txt', 'added'
            end
          end

          rule = TestRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)

          Dir.mktmpdir do |dir|
            File.write(File.join(dir, 'unchanged.txt'), 'same')

            result = Dir.chdir(dir) { rule.send(:run_init_generator_locally, generator_class) }

            assert_equal({ 'added.txt' => 'added' }, result)
          end
        end

        def test_local_checkout_is_true_when_a_remote_matches_this_repo
          ::Git.stubs(:open).with('.').returns(stub(remotes: [stub(url: 'https://github.com/org/repo.git')]))
          rule = TestRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)

          assert rule.send(:local_checkout?)
        end

        def test_local_checkout_is_false_when_no_remote_matches_this_repo
          ::Git.stubs(:open).with('.').returns(stub(remotes: [stub(url: 'https://github.com/org/other.git')]))
          rule = TestRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)

          refute rule.send(:local_checkout?)
        end

        def test_local_checkout_is_false_when_not_run_inside_a_git_repo
          ::Git.stubs(:open).with('.').raises(ArgumentError)
          rule = TestRule.new(mock, 'rule', stub(full_name: 'org/repo'), mock)

          refute rule.send(:local_checkout?)
        end

        def test_rule_id_defaults_to_the_feature_path
          assert_equal 'audit/github/test_rule', TestRule.rule_id
        end

        def test_rule_id_override_is_inherited_and_used_by_the_registry
          # Like a plugin's own base class giving all its rules short IDs
          plugin_base = Class.new(Rules::Base) { def self.rule_id = 'plugin/short' }

          assert_equal 'plugin/short', Rules::Registry.id_for(Class.new(plugin_base), :plugin_rule)
        end

        def test_anonymous_rule_id_falls_back_to_the_registered_name
          assert_equal 'some_rule', Rules::Registry.id_for(Class.new(Rules::Base), :some_rule)
        end

        def test_source_root_is_inherited_by_subclasses
          plugin_base = Class.new(Rules::Base) { source_root Pathname.new('/plugin/templates') }

          assert_equal Pathname.new('/plugin/templates'), Class.new(plugin_base).source_root
          assert_nil TestRule.source_root
        end

        def test_source_file_helpers_raise_a_clear_error_without_a_source_root
          rule = TestRule.new(stub(contents: stub(content: Base64.encode64('x'))), 'rule', stub(full_name: 'o/r'), nil)

          error = assert_raises(ArgumentError) { rule.send(:repo_file_matches_source_file?, 'README.md') }
          assert_match(/TestRule has no source_root/, error.message)
        end

        def test_repo_file_contents_fetches_each_path_once
          client = mock
          client.expects(:contents).with('o/r', path: 'a.md').once.returns(stub(content: Base64.encode64('a')))
          rule = TestRule.new(client, 'rule', stub(full_name: 'o/r'), nil)

          2.times { assert_equal 'a', rule.send(:repo_file_contents, 'a.md') }
        end

        def test_repo_file_contains_source_file_is_deprecated_but_still_a_substring_check
          rule_class = Class.new(Rules::Base) { source_root WayOfWorking.root }
          client = stub(contents: stub(content: Base64.encode64("before\n#{File.read(WayOfWorking.root.join('Gemfile'))}")))
          rule = rule_class.new(client, 'rule', stub(full_name: 'o/r'), nil)

          _, err = capture_io { assert rule.send(:repo_file_contains_source_file?, 'Gemfile') }
          assert_match(/DEPRECATION WARNING: repo_file_contains_source_file\? is deprecated and will be removed from way_of_working 3\.0 \(it passes/, err)
          refute rule.send(:repo_file_matches_source_file?, 'Gemfile')
        end

        def test_rules_defining_valid_are_deprecated
          rule_class = Class.new(Rules::Base) { def valid? = true }
          rule_class.stubs(:name).returns('OldRule')

          _, err = capture_io { assert_equal :passed, rule_class.new(nil, 'rule', stub(full_name: 'o/r'), nil).status }
          assert_match(/DEPRECATION WARNING: Defining valid\? in OldRule is deprecated; define validate instead\. /, err)
          assert_match(/Support for valid\? will be removed in way_of_working 3\.0/, err)
        end

        def test_register_raises_when_rule_ids_clash
          Rules::Registry.register(Class.new(Rules::Base) { def self.rule_id = 'same' }, :first_rule)

          error = assert_raises(ArgumentError) do
            Rules::Registry.register(Class.new(Rules::Base) { def self.rule_id = 'same' }, :second_rule)
          end
          assert_match(/"same" is already used/, error.message)
        ensure
          Rules::Registry.unregister(:first_rule, :second_rule)
        end
      end
    end
  end
end
