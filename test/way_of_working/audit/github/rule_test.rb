# frozen_string_literal: true

require 'test_helper'

module WayOfWorking
  module Audit
    module Github
      class TestRule < Rules::Base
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
