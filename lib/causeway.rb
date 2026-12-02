# frozen_string_literal: true

require_relative "causeway/version"
require_relative "causeway/configuration"
require_relative "causeway/publishers/base"
require_relative "causeway/publishers/bluesky"
require_relative "causeway/publishers/linkedin"
require_relative "causeway/publishers/mastodon"

module Causeway
  class Error < StandardError; end
end
