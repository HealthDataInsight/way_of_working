# frozen_string_literal: true

# ndr_dev_support and rubocop are development tools, not runtime dependencies
# of this gem, so a host Rakefile without them still loads and just skips
# the tasks that need them.
begin
  require 'ndr_dev_support/tasks'
rescue LoadError
  warn 'way_of_working: add ndr_dev_support to your Gemfile to enable rake audit:gems'
else
  # Resolve against this gem, not $LOAD_PATH, so another gem's
  # lib/tasks/audit_gems.rake can't be loaded in its place.
  load File.expand_path('../tasks/audit_gems.rake', __dir__)
end

begin
  require 'rubocop/rake_task'
rescue LoadError
  warn 'way_of_working: add rubocop to your Gemfile to enable rake rubocop'
else
  RuboCop::RakeTask.new
end
