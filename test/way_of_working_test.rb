# frozen_string_literal: true

require 'test_helper'

# This class provides the most basic of tests
class WayOfWorkingTest < ActiveSupport::TestCase
  test 'it has a version number' do
    refute_nil ::WayOfWorking::VERSION
  end

  test 'load_plugins requires each way_of_working-* gem once' do
    WayOfWorking.expects(:require).with('way_of_working/for/hdi/plugin').once
    WayOfWorking.expects(:require).with('way_of_working/code_linting/hdi/plugin').once

    WayOfWorking.load_plugins(
      %w[way_of_working-for-hdi way_of_working way_of_working-for-hdi rake
         way_of_working-code_linting-hdi].map { |name| stub(name: name) }
    )
  end

  test 'load_plugins skips a plugin that fails to load, with a warning, and loads the rest' do
    WayOfWorking.expects(:require).with('way_of_working/docs_only/plugin').
      raises(LoadError, 'cannot load such file -- way_of_working/docs_only/plugin')
    WayOfWorking.expects(:require).with('way_of_working/for/hdi/plugin').once

    _, err = capture_io do
      WayOfWorking.load_plugins(%w[way_of_working-docs_only way_of_working-for-hdi].map { |name| stub(name: name) })
    end

    assert_match(/way_of_working: skipped plugin way_of_working-docs_only \(cannot load such file/, err)
  end
end
