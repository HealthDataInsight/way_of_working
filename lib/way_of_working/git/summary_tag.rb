# frozen_string_literal: true

require 'git'

module WayOfWorking
  module Git
    # This convenience class holds a summary of a git tag
    class SummaryTag
      attr_accessor :change_type, :commit_date, :name

      def initialize(name, commit_date)
        @name = name
        @commit_date = commit_date
      end

      # This method returns the tag version as a Gem::Version
      def version
        Gem::Version.new(name.sub(/\Av\.?/, ''))
      end

      # Sorts by version (then date), so backported releases sit with their release line
      def <=>(other)
        [version, commit_date] <=> [other.version, other.commit_date]
      end
    end
  end
end
