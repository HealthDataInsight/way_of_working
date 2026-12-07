# frozen_string_literal: true

require 'test_helper'
require 'git'
require 'open-uri'
require 'rake'
require 'rubygems/package'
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
      in_repo(user_name: "O'Brien';touch pwned;'") do |git|
        gem_path = vendor_gem('example', '1.0.0')
        sha = commit(git)
        digest = Digest::SHA256.file(gem_path).hexdigest

        published(digest)
        TOPLEVEL_BINDING.receiver.expects(:system).with(
          'bundle', 'exec', 'rake', 'audit:safe',
          "release=#{sha}", "file=#{gem_path}", "reviewed_by=O'Brien';touch pwned;'",
          "comments=Checksum matches published version on rubygems.org (#{digest})"
        ).returns(true)

        run_audit
      end
    end

    test 'audit:gems looks up native gems by their real version and platform' do
      in_repo do |git|
        gem_path = vendor_gem('nokogiri', '1.18.10', 'x86_64-linux-musl')
        commit(git)

        URI.expects(:parse).
          with('https://rubygems.org/api/v2/rubygems/nokogiri/versions/1.18.10.json?platform=x86_64-linux-musl').
          returns(stub(read: %({"sha":"#{Digest::SHA256.file(gem_path).hexdigest}","yanked":false})))
        TOPLEVEL_BINDING.receiver.stubs(:system).returns(true)

        run_audit
      end
    end

    test 'audit:gems fails a gem that is not on rubygems.org' do
      in_repo do |git|
        vendor_gem('private_gem', '1.5')
        commit(git)
        URI::HTTPS.any_instance.stubs(:read).raises(OpenURI::HTTPError.new('404 Not Found', StringIO.new))

        assert_audit_fails(%r{Unverified: vendor/cache/private_gem-1\.5\.gem \(OpenURI::HTTPError})
      end
    end

    test 'audit:gems fails a file it cannot read as a gem, and still checks the others' do
      in_repo do |git|
        File.write('vendor/cache/broken-1.0.0.gem', 'not a gem')
        gem_path = vendor_gem('example', '1.0.0')
        commit(git)
        published(Digest::SHA256.file(gem_path).hexdigest)
        TOPLEVEL_BINDING.receiver.expects(:system).returns(true)

        assert_audit_fails(%r{Unverified: vendor/cache/broken-1\.0\.0\.gem})
      end
    end

    private

    def in_repo(user_name: 'Test')
      Dir.mktmpdir do |dir|
        git = ::Git.init(dir)
        git.config('user.name', user_name)
        git.config('user.email', 'test@example.com')
        git.config('commit.gpgsign', 'false')
        FileUtils.mkdir_p(File.join(dir, 'vendor/cache'))
        Dir.chdir(dir) { yield git }
      end
    end

    # Builds a real .gem in vendor/cache and returns its path
    def vendor_gem(name, version, platform = Gem::Platform::RUBY)
      spec = Gem::Specification.new do |s|
        s.name = name
        s.version = version
        s.platform = platform
        s.summary = name
        s.authors = ['Test']
        s.files = []
      end
      Dir.chdir('vendor/cache') { File.join('vendor/cache', Gem::Package.build(spec, true)) }
    end

    def commit(git)
      git.add(all: true)
      git.commit('Vendor gems')
      git.log(1).first.sha
    end

    def published(digest)
      URI::HTTPS.any_instance.stubs(:read).returns(%({"sha":"#{digest}","yanked":false}))
    end

    def run_audit
      Rake::Task['audit:gems'].invoke
    end

    def assert_audit_fails(message)
      out, = capture_io do
        error = assert_raises(SystemExit) { run_audit }
        assert_not error.success?
      end
      assert_match message, out
    end
  end
end
