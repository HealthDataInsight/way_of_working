# frozen_string_literal: true

require_relative 'base'

module WayOfWorking
  module SubCommands
    # This class defines the "init" parent command
    class Init < Base
      desc 'all --contact-method [CONTACT METHOD]',
           'This adds all of the available Way of Working components to this project'
      method_option :contact_method
      # Passed through to each generator, as register adds them to the individual commands
      method_option :force, type: :boolean, aliases: '-f', group: :runtime, desc: 'Overwrite files that already exist'
      method_option :pretend, type: :boolean, aliases: '-p', group: :runtime, desc: 'Run but do not make any changes'
      method_option :quiet, type: :boolean, aliases: '-q', group: :runtime, desc: 'Suppress status output'
      method_option :skip, type: :boolean, aliases: '-s', group: :runtime, desc: 'Skip files that already exist'
      def all
        invoke_all
      end
    end
  end
end
