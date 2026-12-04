# frozen_string_literal: true

module Causeway
  module Publishers
    # Posts a status to a Mastodon instance.
    class Mastodon < Base
      # Mastodon's own defaults, used when the instance doesn't report its limits.
      DEFAULT_LIMITS = { max_characters: 500, characters_reserved_per_url: 23 }.freeze

      def name
        "Mastodon"
      end

      # mastodon_max_length if set, otherwise the instance's own limit.
      def max_length
        config.mastodon_max_length || limits[:max_characters]
      end

      # Mastodon counts every link as the same number of characters (23 by default), whatever its real length.
      def text_length(text)
        super(text.gsub(%r{https?://\S+}, "x" * limits[:characters_reserved_per_url]))
      end

      private

      def publish(text, reply_to)
        token = config.mastodon_token
        return { error: "Mastodon token not configured." } unless present?(token)

        response = create_status(text, token, reply_to)
        return api_error(response) unless success?(response)

        data = JSON.parse(response.body)
        { id: data["id"], url: data["url"] }
      end

      def instance
        config.mastodon_instance || "https://mastodon.social"
      end

      # The instance's status limits, fetched once from its public instance API, falling back to DEFAULT_LIMITS.
      def limits
        @limits ||= DEFAULT_LIMITS.merge(fetch_limits)
      end

      def fetch_limits
        response = get(URI("#{instance}/api/v2/instance"))
        return {} unless success?(response)

        statuses = JSON.parse(response.body).dig("configuration", "statuses") || {}
        statuses.slice("max_characters", "characters_reserved_per_url").transform_keys(&:to_sym)
      rescue StandardError
        {}
      end

      def create_status(text, token, reply_to)
        uri = URI("#{instance}/api/v1/statuses")
        request = Net::HTTP::Post.new(uri)
        request["Authorization"] = "Bearer #{token}"
        form = { "status" => text }
        form["in_reply_to_id"] = reply_to if reply_to
        request.set_form_data(form)
        perform(uri, request)
      end
    end
  end
end
