# frozen_string_literal: true

module WayOfWorking
  module Audit
    module Github
      module Generators
        class Exec
          # Backs --rule/--tag/--list-rules: the catalogue of registered rule IDs,
          # names and tags, and whether a given rule is selected by them.
          module RuleSelection
            private

            # Maps each registered rule's ID to its display name and tags.
            # ponytail: allocate skips initialize (which needs a repo), so tags must not depend on instance state
            def rule_catalogue
              @rule_catalogue ||= Array(Rules::Registry.rules).to_h do |name, klass|
                [Rules::Registry.id_for(klass, name), [name, klass.allocate.tags]]
              end
            end

            # ponytail: rules are still built for every repo, only status (the API calls) is skipped
            def rule_selected?(rule, id)
              (options[:rule].nil? || options[:rule].include?(id)) &&
                (options[:tag].nil? || rule.tags.map(&:to_s).intersect?(options[:tag]))
            end
          end
        end
      end
    end
  end
end
