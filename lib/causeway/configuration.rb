# frozen_string_literal: true

# Cross-posts text to social networks.
module Causeway
  # Credentials and settings for each publisher. Values may be callables, resolved on read.
  class Configuration
    attr_writer :bluesky_handle, :bluesky_app_password, :mastodon_token, :mastodon_instance,
                :linkedin_token, :linkedin_organization_id, :linkedin_person_id, :linkedin_api_version,
                :mastodon_max_length, :threads_token, :threads_user_id,
                :threads_status_interval, :threads_status_attempts, :publishers, :template, :extra_tags, :truncate

    def initialize
      @mastodon_instance = "https://mastodon.social"
      @linkedin_api_version = "202608"
      @threads_status_interval = 5
      @threads_status_attempts = 6
      @publishers = %i[mastodon bluesky]
      @template = "{description}\n\n{url}\n\n{tags}"
      @extra_tags = []
      @truncate = true
    end

    def bluesky_handle = resolve(@bluesky_handle)
    def bluesky_app_password = resolve(@bluesky_app_password)
    def mastodon_token = resolve(@mastodon_token)
    def mastodon_instance = resolve(@mastodon_instance)
    def mastodon_max_length = resolve(@mastodon_max_length)
    def linkedin_token = resolve(@linkedin_token)
    def linkedin_organization_id = resolve(@linkedin_organization_id)
    def linkedin_person_id = resolve(@linkedin_person_id)
    def linkedin_api_version = resolve(@linkedin_api_version)
    def threads_token = resolve(@threads_token)
    def threads_user_id = resolve(@threads_user_id)
    def threads_status_interval = resolve(@threads_status_interval)
    def threads_status_attempts = resolve(@threads_status_attempts)
    def publishers = resolve(@publishers)
    def template = resolve(@template)
    def extra_tags = resolve(@extra_tags)
    def truncate = resolve(@truncate)

    private

    def resolve(value)
      value.respond_to?(:call) ? value.call : value
    end
  end

  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset!
      @configuration = Configuration.new
    end
  end
end
