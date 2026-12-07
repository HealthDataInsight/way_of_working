# frozen_string_literal: true

module WayOfWorking
  module Audit
    module Github
      module Generators
        class Exec
          # Turns a rule's status into CLI output, and attempts --fix on a failure.
          module Reporting
            private

            def report(rule, id)
              @rules_checked += 1
              case rule.status
              when :not_applicable
                # Do nothing
              when :passed
                say "  ✅ #{rule.tags.inspect} Passed #{rule.name} (#{id})"
              when :failed
                say "  ❌ #{rule.tags.inspect} Failed #{rule.name} (#{id}): #{rule.errors.to_sentence}"
                @audit_ok = false
                attempt_fix(rule) if options[:fix]
              else
                abort(Rainbow("Unknown response #{rule.status.inspect}").red)
              end
            end

            def attempt_fix(rule)
              case rule.fix!
              in :skipped | :not_needed | :unsupported
                # Nothing to report
              in :pr_already_open
                say('     ↳ Fix already pending in an open pull request', :yellow)
              in [:unsupported, reason]
                say("     ↳ #{reason}", :yellow)
              in [:pr_opened, url]
                say("     ↳ Opened pull request: #{url}", :green)
              end
            end
          end
        end
      end
    end
  end
end
