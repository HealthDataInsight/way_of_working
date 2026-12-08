# frozen_string_literal: true

require 'yaml'
require 'pathname'
require 'thor'

module WayOfWorking
  # Reads and writes ~/.config/way_of_working/config.yaml (or
  # $XDG_CONFIG_HOME/way_of_working/config.yaml), so values like a code of
  # conduct contact method can be set once and reused across CLI invocations
  # instead of being passed as an option every time. Keys are dotted paths
  # namespaced by feature (e.g. "code_of_conduct.contact_method") so future
  # features (e.g. a security contact) can coexist.
  module Config
    class << self
      # An empty or relative XDG_CONFIG_HOME is ignored, as the XDG spec requires, so the
      # config is never read from (or written to) a path relative to the current directory
      def path
        xdg = Pathname.new(ENV['XDG_CONFIG_HOME'].to_s)
        base = xdg.absolute? ? xdg : Pathname.new(Dir.home).join('.config')
        base.join('way_of_working', 'config.yaml')
      end

      def get(dotted_key)
        dotted_key.to_s.split('.').reduce(load_file) { |node, key| node.is_a?(Hash) ? node[key] : nil }
      end

      def set(dotted_key, value)
        keys = dotted_key.to_s.split('.')
        data = load_file
        raise Thor::Error, "#{path} doesn't contain key/value pairs, so it can't be updated" unless data.is_a?(Hash)

        node = keys[0..-2].each_with_index.reduce(data) do |parent, (key, index)|
          parent[key] ||= {}
          next parent[key] if parent[key].is_a?(Hash)

          # Refuse rather than overwrite (or, for a String, substring-replace) a stored value
          raise Thor::Error, "Can't set #{dotted_key}: #{keys[0..index].join('.')} already holds a value"
        end
        node[keys[-1]] = value
        save_file(data)
      end

      private

      def load_file
        return {} unless path.exist?

        YAML.safe_load_file(path) || {}
      end

      def save_file(data)
        path.dirname.mkpath
        path.write(YAML.dump(data))
      end
    end
  end
end
