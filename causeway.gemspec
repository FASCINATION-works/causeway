# frozen_string_literal: true

require_relative "lib/causeway/version"

Gem::Specification.new do |spec|
  spec.name = "causeway"
  spec.version = Causeway::VERSION
  spec.authors = ["Marc Heiligers"]
  spec.email = ["rubygems@heiligers.us"]

  spec.summary = "Publish posts to social media."
  spec.description = "Rubygem for publishing posts to social media."
  spec.homepage = "https://github.com/FASCINATION-works/causeway."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"
  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "https://github.com/FASCINATION-works/causeway/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ Gemfile .gitignore .rspec spec/ .github/ .rubocop.yml])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]
end
