# frozen_string_literal: true

require_relative "causeway/version"
require_relative "causeway/configuration"
require_relative "causeway/publishers/base"
require_relative "causeway/publishers/bluesky"
require_relative "causeway/publishers/linkedin"
require_relative "causeway/publishers/mastodon"
require_relative "causeway/publishers/threads"

# Cross-posts text to social networks.
module Causeway
  class Error < StandardError; end

  PUBLISHERS = {
    bluesky: Publishers::Bluesky,
    linkedin: Publishers::LinkedIn,
    mastodon: Publishers::Mastodon,
    threads: Publishers::Threads
  }.freeze

  class << self
    # Builds post text from the template (configuration.template unless given), replacing {description}, {url}, and
    # {tags}. Tags may be an array or a space-separated string; they and configuration.extra_tags become hashtags.
    def compose(description: "", url: "", tags: [], template: configuration.template)
      tags = tags.split if tags.is_a?(String)
      hashtags = (tags + configuration.extra_tags).map { |tag| "##{tag.delete_prefix("#")}" }.uniq.join(" ")
      template.gsub("{description}", description.to_s).gsub("{url}", url.to_s).gsub("{tags}", hashtags)
              .gsub(/\n{3,}/, "\n\n").strip
    end

    # The configured publishers, in order.
    def publishers
      configuration.publishers.map { |key| PUBLISHERS.fetch(key).new }
    end

    # Posts text to each configured publisher not in skip, truncating it to fit when configuration.truncate is set.
    # reply_to maps a publisher key to the id of the post to reply to there. Yields each publisher and its result as
    # it goes, and returns the results by publisher key.
    def post(text, reply_to: {}, skip: [])
      publishers.reject { |publisher| skip.include?(publisher.key) }.to_h do |publisher|
        body = configuration.truncate ? publisher.truncate(text) : text
        result = publisher.post(body, reply_to: reply_to[publisher.key])
        yield publisher, result if block_given?
        [publisher.key, result]
      end
    end
  end
end
