# frozen_string_literal: true

module Causeway
  module Publishers
    # Posts a status to a Mastodon instance.
    class Mastodon < Base
      def name
        "Mastodon"
      end

      def post(text)
        token = config.mastodon_token
        return { error: "Mastodon token not configured." } unless present?(token)

        response = create_status(text, token)
        return api_error(response) unless success?(response)

        data = JSON.parse(response.body)
        { id: data["id"], url: data["url"] }
      end

      private

      def create_status(text, token)
        instance = config.mastodon_instance || "https://mastodon.social"
        uri = URI("#{instance}/api/v1/statuses")
        request = Net::HTTP::Post.new(uri)
        request["Authorization"] = "Bearer #{token}"
        request.set_form_data("status" => text)
        perform(uri, request)
      end
    end
  end
end
