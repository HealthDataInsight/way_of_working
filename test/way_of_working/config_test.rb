# frozen_string_literal: true

require 'test_helper'
require 'tmpdir'
require 'yaml'

module WayOfWorking
  # This class tests WayOfWorking::Config
  class ConfigTest < ActiveSupport::TestCase
    setup do
      @config_path = Pathname.new(Dir.mktmpdir).join('config.yaml')
      Config.stubs(:path).returns(@config_path)
    end

    test 'get returns nil when nothing is stored, without creating a file' do
      assert_nil Config.get('code_of_conduct.contact_method')
      refute @config_path.exist?
    end

    test 'set then get round-trips a nested dotted key' do
      Config.set('code_of_conduct.contact_method', 'foo@bar.com')

      assert_equal 'foo@bar.com', Config.get('code_of_conduct.contact_method')
      assert_equal({ 'code_of_conduct' => { 'contact_method' => 'foo@bar.com' } }, YAML.safe_load_file(@config_path))
    end

    test 'set preserves sibling keys already on disk' do
      Config.set('code_of_conduct.contact_method', 'foo@bar.com')
      Config.set('security.contact_method', 'security@bar.com')

      assert_equal 'foo@bar.com', Config.get('code_of_conduct.contact_method')
      assert_equal 'security@bar.com', Config.get('security.contact_method')
    end

    test 'get returns nil for a key nested under a non-hash value' do
      Config.set('code_of_conduct.contact_method', 'foo@bar.com')

      assert_nil Config.get('code_of_conduct.contact_method.oops')
    end

    test 'set refuses a key nested under a stored value, without changing it' do
      Config.set('a.b', 'contact_method here')

      error = assert_raises(Thor::Error) { Config.set('a.b.contact_method', 'X') }

      assert_match(/a\.b already holds a value/, error.message)
      assert_equal 'contact_method here', Config.get('a.b')
    end

    test 'set refuses to update a file that is not key/value pairs' do
      @config_path.write("- just\n- a list\n")

      assert_raises(Thor::Error) { Config.set('code_of_conduct.contact_method', 'foo@bar.com') }
      assert_equal "- just\n- a list\n", @config_path.read
    end
  end

  # This class tests where WayOfWorking::Config stores its file
  class ConfigPathTest < ActiveSupport::TestCase
    test 'path uses an absolute XDG_CONFIG_HOME' do
      with_xdg('/custom/config') do
        assert_equal Pathname.new('/custom/config/way_of_working/config.yaml'), Config.path
      end
    end

    test 'path ignores an empty or relative XDG_CONFIG_HOME' do
      ['', 'relative/dir', '.'].each do |value|
        with_xdg(value) do
          assert_equal Pathname.new(Dir.home).join('.config/way_of_working/config.yaml'), Config.path, value.inspect
        end
      end
    end

    private

    def with_xdg(value)
      original = ENV.fetch('XDG_CONFIG_HOME', nil)
      ENV['XDG_CONFIG_HOME'] = value
      yield
    ensure
      ENV['XDG_CONFIG_HOME'] = original
    end
  end
end
