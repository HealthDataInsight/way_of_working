# frozen_string_literal: true

require 'test_helper'
require 'git'
require 'rake'
require 'tmpdir'

module WayOfWorking
  # Tests the rake tasks shipped by way_of_working/tasks
  class TasksTest < ActiveSupport::TestCase
    setup do
      @original_rake_app = Rake.application
      Rake.application = Rake::Application.new
      load File.expand_path('../../lib/way_of_working/tasks.rb', __dir__)
    end

    teardown do
      Rake.application = @original_rake_app
    end

    test 'audit:gems passes untrusted values to audit:safe without a shell' do
      Dir.mktmpdir do |dir|
        gem_path = 'vendor/cache/example-1.0.0.gem'
        git = ::Git.init(dir)
        git.config('user.name', "O'Brien';touch pwned;'")
        git.config('user.email', 'test@example.com')
        git.config('commit.gpgsign', 'false')
        FileUtils.mkdir_p(File.join(dir, 'vendor/cache'))
        File.write(File.join(dir, gem_path), 'gem')
        git.add(all: true)
        git.commit('Vendor gem')
        sha = git.log(1).first.sha
        digest = Digest::SHA256.hexdigest('gem')

        URI::HTTPS.any_instance.stubs(:read).returns(%({"sha":"#{digest}","yanked":false}))
        TOPLEVEL_BINDING.receiver.expects(:system).with(
          'bundle', 'exec', 'rake', 'audit:safe',
          "release=#{sha}", "file=#{gem_path}", "reviewed_by=O'Brien';touch pwned;'",
          "comments=Checksum matches published version on rubygems.org (#{digest})"
        ).returns(true)

        Dir.chdir(dir) { Rake::Task['audit:gems'].invoke }
      end
    end
  end
end
