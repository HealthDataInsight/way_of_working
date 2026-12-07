# frozen_string_literal: true

require 'test_helper'
require 'way_of_working/audit/github'

module WayOfWorking
  module Audit
    module Github
      module Generators
        class ExecTest < Rails::Generators::TestCase
          tests WayOfWorking::Audit::Github::Generators::Exec
          destination File.expand_path('../../../../../tmp', __dir__)

          setup do
            # Set required environment variables
            ENV['GITHUB_TOKEN'] = 'test_token'
            ENV['GITHUB_ORGANISATION'] = 'test_org'

            # Mock Git operations
            mock_git = mock
            mock_git.stubs(:remotes).returns([
                                               stub(url: 'https://github.com/test_org/test_repo.git')
                                             ])
            ::Git.stubs(:open).returns(mock_git)
          end

          teardown do
            # Clean up environment variables
            ENV.delete('GITHUB_TOKEN')
            ENV.delete('GITHUB_ORGANISATION')
          end

          test 'generator has all option' do
            assert generator_class.class_options.key?(:all)
            assert_equal :boolean, generator_class.class_options[:all].type
            assert_equal false, generator_class.class_options[:all].default
          end

          test 'generator has topic option' do
            assert generator_class.class_options.key?(:topic)
            assert_equal :string, generator_class.class_options[:topic].type
            assert_nil generator_class.class_options[:topic].default
          end

          test 'generator has public option' do
            assert generator_class.class_options.key?(:public)
            assert_equal :boolean, generator_class.class_options[:public].type
            assert_equal false, generator_class.class_options[:public].default
          end

          test 'generator has fix option' do
            assert generator_class.class_options.key?(:fix)
            assert_equal :boolean, generator_class.class_options[:fix].type
            assert_equal false, generator_class.class_options[:fix].default
          end

          test 'audit_github command exposes generator options to help' do
            assert_equal generator_class.class_options,
                         WayOfWorking::SubCommands::Exec.commands['audit_github'].options
          end

          test 'generator has name option' do
            assert generator_class.class_options.key?(:name)
            assert_equal :array, generator_class.class_options[:name].type
            assert_nil generator_class.class_options[:name].default
          end

          test 'prep_audit passes fix option to auditor when false' do
            Auditor.expects(:new).with('test_token', 'test_org', false).returns(stub(repositories: []))

            build_generator({}).prep_audit
          end

          test 'prep_audit passes fix option to auditor when true' do
            Auditor.expects(:new).with('test_token', 'test_org', true).returns(stub(repositories: []))

            build_generator(fix: true).prep_audit
          end

          test 'filter_all_if_specified filters repositories when all is false' do
            generator = prepped_generator({}, repo('test_repo'), repo('other_repo'))
            generator.stubs(:github_organisation_remotes).returns(['test_repo'])
            generator.filter_all_if_specified

            # Should only include test_repo (from git remotes)
            assert_equal ['test_repo'], repository_names(generator)
          end

          test 'filter_all_if_specified does not filter repositories when all is true' do
            generator = prepped_generator({ all: true }, repo('test_repo'), repo('other_repo'))
            generator.filter_all_if_specified

            assert_equal %w[test_repo other_repo], repository_names(generator)
          end

          test 'filter_by_topic_if_specified filters repositories by topic when topic is specified' do
            generator = prepped_generator({ all: true, topic: 'way-of-working' },
                                          repo('test_repo', topics: %w[way-of-working ruby]),
                                          repo('other_repo', topics: ['python']),
                                          repo('third_repo', topics: ['way-of-working']))
            generator.filter_by_topic_if_specified

            assert_equal %w[test_repo third_repo], repository_names(generator)
          end

          test 'filter_by_visibility_if_specified filters repositories to only public when public is true' do
            generator = prepped_generator({ all: true, public: true },
                                          repo('public_repo', private?: false),
                                          repo('private_repo', private?: true),
                                          repo('another_public_repo', private?: false))
            generator.filter_by_visibility_if_specified

            assert_equal %w[public_repo another_public_repo], repository_names(generator)
          end

          test 'filter_by_name_array_if_specified filters repositories by name when name is specified' do
            generator = prepped_generator({ all: true, name: ['structured_store'] },
                                          repo('structured_store'), repo('other_repo'), repo('another_repo'))
            generator.filter_by_name_array_if_specified

            assert_equal ['structured_store'], repository_names(generator)
          end

          test 'filter_all_if_specified does not filter when name is specified without all' do
            generator = prepped_generator({ name: ['structured_store'] },
                                          repo('structured_store'), repo('other_repo'), repo('test_repo'))
            generator.stubs(:github_organisation_remotes).returns(['test_repo'])
            generator.filter_all_if_specified

            # Should include all repos because --name implies --all
            assert_equal %w[structured_store other_repo test_repo], repository_names(generator)
          end

          test 'filter_by_name_array_if_specified filters repositories by multiple names when multiple names are specified' do
            generator = prepped_generator({ all: true, name: %w[structured_store another_repo] },
                                          repo('structured_store'), repo('other_repo'), repo('another_repo'))
            generator.filter_by_name_array_if_specified

            assert_equal %w[structured_store another_repo], repository_names(generator)
          end

          test 'combines topic and public filters when both are specified' do
            generator = prepped_generator({ all: true, topic: 'way-of-working', public: true },
                                          repo('public_with_topic', private?: false, topics: ['way-of-working']),
                                          repo('private_with_topic', private?: true, topics: ['way-of-working']),
                                          repo('public_without_topic', private?: false, topics: ['other']),
                                          repo('private_without_topic', private?: true, topics: ['other']))
            generator.filter_by_topic_if_specified
            generator.filter_by_visibility_if_specified

            assert_equal ['public_with_topic'], repository_names(generator)
          end

          test 'run_audit calls fix! on a failed rule when the fix option is set' do
            failing_rule = stub(status: :failed, tags: [:way_of_working], name: 'Some Rule', errors: ['boom'])
            failing_rule.expects(:fix!).returns(:skipped)
            Rules::Registry.stubs(:id_for).returns('some/rule')
            mock_repo = stub(name: 'test_repo', archived?: false, description: 'desc', language: 'Ruby', topics: [],
                             private?: false)
            mock_auditor = mock
            mock_auditor.stubs(:repositories).returns([mock_repo])
            mock_auditor.stubs(:audit).yields(failing_rule)
            Auditor.stubs(:new).returns(mock_auditor)

            generator = generator_class.new([], { fix: true }, {})
            generator.instance_variable_set(:@github_token, 'test_token')
            generator.instance_variable_set(:@github_organisation, 'test_org')
            generator.prep_audit

            capture(:stdout) { generator.run_audit }
          end

          test 'run_audit does not call fix! on a failed rule when the fix option is not set' do
            failing_rule = stub(status: :failed, tags: [:way_of_working], name: 'Some Rule', errors: ['boom'])
            failing_rule.expects(:fix!).never
            Rules::Registry.stubs(:id_for).returns('some/rule')
            mock_repo = stub(name: 'test_repo', archived?: false, description: 'desc', language: 'Ruby', topics: [],
                             private?: false)
            mock_auditor = mock
            mock_auditor.stubs(:repositories).returns([mock_repo])
            mock_auditor.stubs(:audit).yields(failing_rule)
            Auditor.stubs(:new).returns(mock_auditor)

            generator = generator_class.new([], {}, {})
            generator.instance_variable_set(:@github_token, 'test_token')
            generator.instance_variable_set(:@github_organisation, 'test_org')
            generator.prep_audit

            capture(:stdout) { generator.run_audit }
          end

          test 'attempt_fix reports nothing for skipped, not_needed or bare unsupported results' do
            generator = generator_class.new([], {}, {})

            %i[skipped not_needed unsupported].each do |result|
              rule = stub(fix!: result)
              output = capture(:stdout) { generator.send(:attempt_fix, rule) }
              assert_empty output
            end
          end

          test 'attempt_fix reports an already-open pull request' do
            generator = generator_class.new([], {}, {})
            rule = stub(fix!: :pr_already_open)

            output = capture(:stdout) { generator.send(:attempt_fix, rule) }

            assert_match(/already pending in an open pull request/, output)
          end

          test 'attempt_fix reports the reason when a rule declines to fix with one' do
            generator = generator_class.new([], {}, {})
            rule = stub(fix!: [:unsupported, 'run it locally instead'])

            output = capture(:stdout) { generator.send(:attempt_fix, rule) }

            assert_match(/run it locally instead/, output)
          end

          test 'attempt_fix reports the opened pull request url' do
            generator = generator_class.new([], {}, {})
            rule = stub(fix!: [:pr_opened, 'https://github.com/org/repo/pull/1'])

            output = capture(:stdout) { generator.send(:attempt_fix, rule) }

            assert_match(%r{Opened pull request: https://github.com/org/repo/pull/1}, output)
          end

          test 'combines name, topic and public filters when all are specified' do
            generator = prepped_generator({ all: true, name: ['structured_store'], topic: 'way-of-working',
                                            public: true },
                                          repo('structured_store', private?: false, topics: ['way-of-working']),
                                          repo('other_store', private?: true, topics: ['way-of-working']),
                                          repo('structured_store', private?: false, topics: ['other']),
                                          repo('public_with_topic', private?: false, topics: ['way-of-working']))
            generator.filter_by_name_array_if_specified
            generator.filter_by_topic_if_specified
            generator.filter_by_visibility_if_specified

            # Should only include public structured_store with 'way-of-working' topic
            assert_equal ['structured_store'], repository_names(generator)
          end

          test 'list_rules prints each rule ID and name, then exits' do
            out, = capture_io do
              assert_raises(SystemExit) { build_generator(list_rules: true).list_rules_if_requested }
            end

            assert_match(/^readme_badge +Project README and Way of Working badge \[:way_of_working\]$/, out)
          end

          test 'check_rule_option aborts on an unknown rule ID' do
            _, err = capture_io do
              assert_raises(SystemExit) { build_generator(rule: %w[readme_badge nope]).check_rule_option }
            end

            assert_match(/Unknown rule: nope\. Valid rules: .*readme_badge/, err)
          end

          test 'check_rule_option accepts known rule IDs' do
            assert_nil build_generator(rule: %w[readme_badge]).check_rule_option
          end

          test 'run_audit only checks the rules named by --rule' do
            selected = stub(name: 'Selected', tags: [], status: :passed)
            skipped = stub(name: 'Skipped')
            skipped.expects(:status).never
            Rules::Registry.stubs(:id_for).returns('selected/rule', 'skipped/rule')

            assert_match(%r{Passed Selected \(selected/rule\)}, audit_output({ rule: %w[selected/rule] }, selected, skipped))
          end

          test 'run_audit reports the rule_id a plugin rule overrides' do
            rule = Class.new(Rules::Base) { def self.rule_id = 'short' }.allocate
            rule.name = 'Long name'
            rule.errors = ['broken']
            rule.stubs(:status).returns(:failed)

            assert_match(/Failed Long name \(short\): broken/, audit_output({}, rule))
          end

          test 'run_audit only checks rules with a tag named by --tag' do
            selected = stub(name: 'Selected', tags: %i[cis cis_level1], status: :passed)
            skipped = stub(name: 'Skipped', tags: %i[cis])
            skipped.expects(:status).never
            Rules::Registry.stubs(:id_for).returns('selected/rule', 'skipped/rule')

            assert_match(/Passed Selected/, audit_output({ tag: %w[cis_level1] }, selected, skipped))
          end

          test 'run_audit requires both --rule and --tag to match' do
            skipped = stub(name: 'Skipped', tags: %i[way_of_working])
            skipped.expects(:status).never
            Rules::Registry.stubs(:id_for).returns('skipped/rule')

            audit_output({ rule: %w[skipped/rule], tag: %w[cis] }, skipped)
          end

          test 'check_tag_option accepts tags added by an instance-level tags override' do
            # Like the CIS Benchmark plugin, which adds :cis_level1 in an instance method
            Rules::Registry.register(Class.new(Rules::Base) { def tags = super << :cis_level1 }, :tagged_rule)

            assert_nil build_generator(tag: %w[way_of_working cis_level1]).check_tag_option
          ensure
            Rules::Registry.unregister(:tagged_rule)
          end

          test 'check_tag_option aborts on an unknown tag' do
            _, err = capture_io do
              assert_raises(SystemExit) { build_generator(tag: %w[nope]).check_tag_option }
            end

            assert_match(/Unknown tag: nope\. Valid tags: .*way_of_working/, err)
          end

          test 'github_organisation_remotes reads HTTPS and SSH remotes with or without .git' do
            urls = %w[https://github.com/test_org/plain https://github.com/test_org/dotgit.git
                      git@github.com:test_org/scp.git ssh://git@github.com/test_org/ssh
                      https://github.com/test_org_other/not_ours.git https://gitlab.com/test_org/elsewhere.git]
            ::Git.stubs(:open).returns(stub(remotes: urls.map { |url| stub(url: url) }))

            assert_equal %w[plain dotgit scp ssh], build_generator({}).send(:github_organisation_remotes)
          end

          test 'github_organisation_remotes is empty outside a git checkout' do
            ::Git.stubs(:open).raises(ArgumentError)

            assert_empty build_generator({}).send(:github_organisation_remotes)
          end

          test 'check_github_organisation_remotes does not need a GitHub remote with --all or --name' do
            ::Git.stubs(:open).returns(stub(remotes: []))

            capture_io do
              build_generator(all: true).check_github_organisation_remotes
              build_generator(name: %w[repo]).check_github_organisation_remotes
              assert_raises(SystemExit) { build_generator({}).check_github_organisation_remotes }
            end
          end

          test 'run_audit reports an API error for one repo and carries on' do
            generator = build_generator({})
            generator.instance_variable_set(:@repositories, [audit_repo('broken'), audit_repo('fine')])
            auditor = stub
            auditor.stubs(:audit).with { |repo| repo.name == 'broken' }.raises(Octokit::Forbidden)
            auditor.stubs(:audit).with { |repo| repo.name == 'fine' }.
              yields(stub(name: 'Fine', tags: [], status: :passed))
            generator.instance_variable_set(:@auditor, auditor)
            Rules::Registry.stubs(:id_for).returns('fine/rule')

            out = capture_io { generator.run_audit }.first

            assert_match(/Error auditing broken: Octokit::Forbidden/, out)
            assert_match(/Passed Fine/, out)
            assert_equal false, generator.instance_variable_get(:@audit_ok)
          end

          test 'run_audit aborts with a clear message when rate limited' do
            generator = build_generator({})
            generator.instance_variable_set(:@repositories, [audit_repo('test_repo')])
            generator.instance_variable_set(:@auditor, stub.tap { |a| a.stubs(:audit).raises(Octokit::TooManyRequests) })

            _, err = capture_io { assert_raises(SystemExit) { generator.run_audit } }

            assert_match(/rate limit reached/, err)
          end

          test 'run_last fails when no repository and rule matched the filters' do
            generator = build_generator(name: %w[typo])
            generator.instance_variable_set(:@repositories, [])
            generator.start_timer
            capture_io { generator.run_audit }

            _, err = capture_io { assert_raises(SystemExit) { generator.run_last } }

            assert_match(/Nothing was audited/, err)
          end

          private

          def audit_repo(name)
            repo(name, private?: false, description: '', language: '', topics: [])
          end

          def repo(name, **attributes)
            stub(name: name, archived?: false, **attributes)
          end

          def build_generator(options)
            generator = generator_class.new([], options, {})
            generator.instance_variable_set(:@github_token, 'test_token')
            generator.instance_variable_set(:@github_organisation, 'test_org')
            generator
          end

          # Returns a generator that has run prep_audit against an auditor stubbed with these repos
          def prepped_generator(options, *repositories)
            Auditor.stubs(:new).returns(stub(repositories: repositories))
            generator = build_generator(options)
            generator.prep_audit
            generator
          end

          # Runs the audit over one repo whose auditor yields these rules, and returns the output
          def audit_output(options, *rules)
            generator = build_generator(options)
            generator.instance_variable_set(:@repositories, [audit_repo('test_repo')])
            auditor = stub
            auditor.stubs(:audit).multiple_yields(*rules.map { |rule| [rule] })
            generator.instance_variable_set(:@auditor, auditor)

            capture_io { generator.run_audit }.first
          end

          def repository_names(generator)
            generator.instance_variable_get(:@repositories).map(&:name)
          end
        end
      end
    end
  end
end
