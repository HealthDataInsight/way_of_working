require 'test_helper'
require 'way_of_working/inclusive_language/alex'

module WayOfWorking
  module InclusiveLanguage
    module Alex
      module Generators
        # This class tests the InclusiveLanguage::Init generator
        class InitTest < Rails::Generators::TestCase
          tests WayOfWorking::InclusiveLanguage::Alex::Generators::Init
          destination WayOfWorking.root.join('tmp/generators')
          setup :prepare_destination

          test 'generator runs without errors' do
            assert_nothing_raised do
              run_generator
            end
          end

          test 'file is created and revoked' do
            run_generator

            assert_file '.github/workflows/inclusive-language.yml'
            assert_file '.alexignore'
            assert_file '.alexrc'
            assert_file 'docs/way_of_working/inclusive-language.md'

            run_generator [], behavior: :revoke

            assert_no_file '.github/workflows/inclusive-language.yml'
            assert_no_file '.alexignore'
            assert_no_file '.alexrc'
            assert_no_file 'docs/way_of_working/inclusive-language.md'
          end

          test 'badge is added to the README badge holder and revoked' do
            Init.any_instance.stubs(:github_url).returns('https://github.com/org/repo')
            prepare_readme_with_badge_holder

            run_generator

            badge = '[![Inclusive Language](https://github.com/org/repo/actions/workflows/inclusive-language.yml/badge.svg)]' \
                    '(https://github.com/org/repo/actions/workflows/inclusive-language.yml)'
            assert_file 'README.md', /#{Regexp.escape(badge)}\n<!-- Way of Working: Badge Holder End -->/

            run_generator [], behavior: :revoke

            assert_file('README.md') { |content| refute_includes content, 'Inclusive Language' }
          end

          test 'badge is not added without a GitHub remote' do
            Init.any_instance.stubs(:github_url).returns(nil)
            prepare_readme_with_badge_holder

            run_generator

            assert_file('README.md') { |content| refute_includes content, 'Inclusive Language' }
          end

          test 'README is not created if missing' do
            Init.any_instance.stubs(:github_url).returns('https://github.com/org/repo')

            run_generator

            assert_no_file 'README.md'
          end

          # This repo generates its own copies, so a fix made only to the copy would be lost on the next init
          test "this repo's generated files match the templates" do
            GithubAuditRule::SOURCE_FILES.each do |path|
              assert_equal File.read(Init.source_root.join(path)), File.read(WayOfWorking.root.join(path)), path
            end
          end

          test 'CI and exec inclusive_language run the same alex version' do
            workflow = File.read(Init.source_root.join('.github/workflows/inclusive-language.yml'))

            assert_includes workflow, "npx --yes alex@#{Exec::ALEX_VERSION} --why"
          end

          test 'github_url handles https and ssh remotes' do
            {
              'https://github.com/org/repo' => 'https://github.com/org/repo',
              'https://github.com/org/repo.git' => 'https://github.com/org/repo',
              'git@github.com:org/repo' => 'https://github.com/org/repo',
              'git@github.com:org/my.repo.git' => 'https://github.com/org/my.repo',
              'ssh://git@github.com/org/repo.git' => 'https://github.com/org/repo',
              'https://gitlab.com/org/repo' => nil,
              nil => nil
            }.each do |remote_url, expected|
              assert_github_url expected, remote_url
            end
          end

          test 'github_url rejects remotes that would inject content into the README badge' do
            [
              'https://github.com/org/foo)](javascript:alert(1)',
              "https://github.com/org/repo\n[evil](https://example.com)",
              'https://github.com/org/repo"><img src=x>',
              'https://my-github.com/evil-org/evil-repo',
              'https://gitlab.example/github.com/evil-org/evil-repo',
              'https://github.com/-org/repo'
            ].each do |remote_url|
              assert_github_url nil, remote_url
            end
          end

          private

          def assert_github_url(expected, remote_url)
            ::WayOfWorking::Git::RepoReader.any_instance.stubs(:likely_upstream_remote_url).returns(remote_url)
            ::Git.stubs(:open).returns(nil)

            actual = Init.new.send(:github_url)
            expected ? assert_equal(expected, actual, remote_url) : assert_nil(actual, remote_url)
          end

          def prepare_readme_with_badge_holder
            File.write(destination_root.join('README.md'), <<~MARKDOWN)
              # Project

              <!-- Way of Working: Main Badge Holder Start -->
              <!-- Way of Working: Additional Badge Holder Start -->
              <!-- Way of Working: Badge Holder End -->
            MARKDOWN
          end
        end
      end
    end
  end
end
