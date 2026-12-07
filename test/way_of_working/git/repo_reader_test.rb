# frozen_string_literal: true

require 'test_helper'

module WayOfWorking
  module Git
    # This class tests WayOfWorking::Git::RepoReader
    class RepoReaderTest < ActiveSupport::TestCase
      test 'summary_tags sorts by version and skips pre-releases' do
        dates = { 'v1.0.0' => Time.utc(2024, 1, 1), 'v1.0.0-rc.1' => Time.utc(2024, 1, 1),
                  'v2.0.0' => Time.utc(2024, 6, 1), 'v1.0.1' => Time.utc(2024, 7, 1) }
        base = stub(tags: dates.keys.map { |name| stub(name: name, objectish: name) })
        dates.each { |name, date| base.stubs(:gcommit).with(name).returns(stub(date: date)) }

        tags = RepoReader.new(base).summary_tags

        assert_equal %w[v1.0.0 v1.0.1 v2.0.0], tags.map(&:name)
        assert_equal %i[major patch major], tags.map(&:change_type)
      end
    end
  end
end
