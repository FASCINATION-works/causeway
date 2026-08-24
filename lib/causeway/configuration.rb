# frozen_string_literal: true

module Causeway
  class Configuration
    attr_writer :bluesky_handle, :bluesky_app_password, :mastodon_token, :mastodon_instance

    def initialize
      @mastodon_instance = "https://mastodon.social"
    end

    def bluesky_handle = resolve(@bluesky_handle)
    def bluesky_app_password = resolve(@bluesky_app_password)
    def mastodon_token = resolve(@mastodon_token)
    def mastodon_instance = resolve(@mastodon_instance)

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
