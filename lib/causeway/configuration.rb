# frozen_string_literal: true

# Cross-posts text to social networks.
module Causeway
  # Credentials and settings for each publisher. Values may be callables, resolved on read.
  class Configuration
    attr_writer :bluesky_handle, :bluesky_app_password, :mastodon_token, :mastodon_instance,
                :linkedin_token, :linkedin_organization_id, :linkedin_person_id, :linkedin_api_version

    def initialize
      @mastodon_instance = "https://mastodon.social"
      @linkedin_api_version = "202608"
    end

    def bluesky_handle = resolve(@bluesky_handle)
    def bluesky_app_password = resolve(@bluesky_app_password)
    def mastodon_token = resolve(@mastodon_token)
    def mastodon_instance = resolve(@mastodon_instance)
    def linkedin_token = resolve(@linkedin_token)
    def linkedin_organization_id = resolve(@linkedin_organization_id)
    def linkedin_person_id = resolve(@linkedin_person_id)
    def linkedin_api_version = resolve(@linkedin_api_version)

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
