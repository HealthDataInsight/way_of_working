# frozen_string_literal: true

module WayOfWorking
  module Audit
    module Github
      module Rules
        # Shared tests for a rule whose fix_file_contents delegates to
        # Fixable#run_init_generator. rule_class and generator are passed in
        # (rather than referenced here) so each including file's own
        # Generators::Init resolves correctly.
        module FixableViaInitGeneratorTest
          def self.included(base)
            base.extend(ClassMethods)
          end

          module ClassMethods
            def test_fix_via_init_generator(rule_class:, generator:, path:, content: 'content')
              define_method(:test_the_rule_is_fixable_via_a_pull_request) do
                rule = rule_class.new(mock, 'rule', stub(full_name: 'org/repo'), mock)

                assert rule.fixable?
                assert_equal :pr, rule.fix_kind
              end

              define_method(:test_fix_file_contents_delegates_to_the_init_generator) do
                rule = rule_class.new(mock, 'rule', stub(full_name: 'org/repo'), mock)
                rule.expects(:run_init_generator).with(generator).returns(path => content)

                assert_equal({ path => content }, rule.send(:fix_file_contents))
              end
            end
          end
        end
      end
    end
  end
end
