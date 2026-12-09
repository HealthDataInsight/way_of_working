# frozen_string_literal: true

require 'git'
require 'thor'
require 'tmpdir'

module WayOfWorking
  module Audit
    module Github
      module Rules
        # Adds --fix support to Rules::Base: the #fix! dispatch, the clone-and-run-a-
        # plugin's-init-generator bridge, and the commit-to-a-branch-and-open-a-pull-
        # request machinery used by fix_kind :pr rules.
        module Fixable
          FIX_BRANCH_PREFIX = 'way-of-working/fix'

          # Override in a rule to opt in to --fix
          def fixable?
            false
          end

          # :api — mutate a repo/org setting directly, nothing to review as a diff
          # :pr  — commit file changes on a branch and open a pull request for review
          def fix_kind
            :api
          end

          # Override to explain why a rule can't be auto-fixed (e.g. it needs a
          # full local clone), surfaced alongside an :unsupported result.
          def unsupported_reason
            nil
          end

          def fix!
            return :skipped unless fix
            return :not_needed unless status == :failed
            return unsupported_result unless fixable?

            fix_kind == :pr ? open_fix_pull_request! : apply_api_fix!
          rescue Thor::Error => e
            [:unsupported, e.message]
          end

          private

          def unsupported_result
            unsupported_reason ? [:unsupported, unsupported_reason] : :unsupported
          end

          # Rules with fix_kind :api override this to mutate a repo/org setting directly.
          def apply_api_fix!
            raise NotImplementedError, "#{self.class} declares fix_kind :api but does not implement apply_api_fix!"
          end

          # Rules with fix_kind :pr override this (typically via run_init_generator or
          # run_init_generator_locally), returning { "path" => "new content" } to commit.
          def fix_file_contents
            raise NotImplementedError, "#{self.class} declares fix_kind :pr but does not implement fix_file_contents"
          end

          def fix_branch_name
            "#{FIX_BRANCH_PREFIX}/#{name.parameterize}"
          end

          def fix_pull_request_title
            "Way of Working: fix #{name}"
          end

          def open_fix_pull_request!
            return :pr_already_open if existing_fix_pull_request

            base_sha = @client.ref(@repo_name, "heads/#{@repo.default_branch}").object.sha
            @client.create_ref(@repo_name, "heads/#{fix_branch_name}", base_sha)
            fix_file_contents.each { |path, content| commit_fix_file(path, content) }

            pull = @client.create_pull_request(@repo_name, @repo.default_branch, fix_branch_name,
                                               fix_pull_request_title)
            [:pr_opened, pull.html_url]
          end

          def existing_fix_pull_request
            owner = @repo_name.split('/').first
            @client.pull_requests(@repo_name, head: "#{owner}:#{fix_branch_name}", state: 'open').first
          end

          def commit_fix_file(path, content)
            existing_sha = blob_sha(path, fix_branch_name)

            if existing_sha
              @client.update_contents(@repo_name, path, fix_pull_request_title, existing_sha, content,
                                      branch: fix_branch_name)
            else
              @client.create_contents(@repo_name, path, fix_pull_request_title, content, branch: fix_branch_name)
            end
          end

          def blob_sha(path, ref)
            @client.contents(@repo_name, path: path, ref: ref).sha
          rescue Octokit::NotFound
            nil
          end

          # Clones this repo into a scratch directory, runs generator_class (a plugin's
          # Thor::Group "init" generator) against it, and returns { "path" => "content" }
          # for whatever it wrote or changed. A generator that raises Thor::Error (e.g. a
          # missing required option it has no config fallback for) is left to propagate —
          # #fix! rescues it into an :unsupported result.
          def run_init_generator(generator_class, generator_options = {})
            Dir.mktmpdir do |dir|
              clone_repo_into(dir)
              run_generator_in(dir, generator_class, generator_options)
            end
          end

          # Like #run_init_generator, but runs generator_class directly against the
          # current working directory instead of a scratch clone. Only correct when that
          # working directory actually is a full local checkout of this repo (see
          # #local_checkout?) — some generators (e.g. Changelog's) read git history via
          # `Git.open('.')` and would read the wrong repo's history from a scratch clone.
          def run_init_generator_locally(generator_class, generator_options = {})
            run_generator_in(Dir.pwd, generator_class, generator_options)
          end

          # True when the current working directory is a local checkout of this repo
          # (matched by its https:// remote URL) — the audited repo may not be one under
          # --all, and even without --all it's only guaranteed for the single repo the
          # command was run from.
          def local_checkout?
            ::Git.open('.').remotes.any? { |remote| remote.url.match?(local_checkout_remote_pattern) }
          rescue ArgumentError
            false
          end

          def local_checkout_remote_pattern
            %r{\Ahttps://github\.com/#{Regexp.escape(@repo_name)}(\.git)?/?\z}
          end

          def run_generator_in(dir, generator_class, generator_options)
            before = snapshot_files(dir)
            generator_class.new([], generator_options, destination_root: dir).invoke_all
            changed_files(dir, before)
          end

          def clone_repo_into(dir)
            url = "https://x-access-token:#{@client.access_token}@github.com/#{@repo_name}.git"
            ::Git.clone(url, dir, branch: @repo.default_branch)
          end

          def snapshot_files(dir)
            Dir.glob("#{dir}/**/*", File::FNM_DOTMATCH).each_with_object({}) do |path, files|
              next unless File.file?(path)
              next if path.split('/').include?('.git')

              files[path] = File.binread(path)
            end
          end

          def changed_files(dir, before)
            snapshot_files(dir).each_with_object({}) do |(path, content), changes|
              changes[path.delete_prefix("#{dir}/")] = content if before[path] != content
            end
          end
        end
      end
    end
  end
end
