namespace :audit do
  desc 'This tasks audits vendored gems, comparing file digests with published ones'
  task :gems do
    require 'digest'
    require 'git'
    require 'json'
    require 'open-uri'
    require 'rainbow'
    require 'rubygems/package'

    git_base = Git.open('.')
    git_user_name = git_base.config('user.name')
    failed = false

    Dir['vendor/cache/*.gem'].each do |path|
      file_digest = Digest::SHA256.file(path).hexdigest

      begin
        # The gem's own spec gives its name, version and platform (e.g. x86_64-linux-musl),
        # which the filename alone can't be parsed for reliably
        spec = Gem::Package.new(path).spec
        api_url = "https://rubygems.org/api/v2/rubygems/#{URI.encode_www_form_component(spec.name)}" \
                  "/versions/#{URI.encode_www_form_component(spec.version.to_s)}.json" \
                  "?platform=#{URI.encode_www_form_component(spec.platform.to_s)}"
        api_result = JSON.parse(URI.parse(api_url).read)
        published_checksum = api_result['sha']

        if api_result['yanked'] == true
          puts Rainbow("Yanked Version: #{path} (#{api_url})").red
          failed = true
        elsif published_checksum == file_digest
          release = git_base.log(1).path(path).first&.sha
          if release.nil?
            puts Rainbow("Not Committed: #{path}").yellow
            next
          end

          # argv form: no shell, so quotes in user.name or the filename stay literal
          safe = system('bundle', 'exec', 'rake', 'audit:safe',
                        "release=#{release}", "file=#{path}", "reviewed_by=#{git_user_name}",
                        "comments=Checksum matches published version on rubygems.org (#{file_digest})")
          failed = true unless safe
        else
          puts Rainbow("Digest Mismatch: #{path} (#{api_url})").red
          puts Rainbow("Published Digest: #{published_checksum}").red
          puts Rainbow("File Digest: #{file_digest}").red
          failed = true
        end
      # Fail closed: a gem that can't be read or looked up (not on rubygems.org, network
      # or parse error) hasn't been verified, so it mustn't pass the audit
      rescue StandardError => e
        puts Rainbow("Unverified: #{path} (#{e.class}: #{e.message})").red
        failed = true
      end
    end

    exit(false) if failed
  end
end
