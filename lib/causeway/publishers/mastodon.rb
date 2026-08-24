# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Causeway
  module Publishers
    class Mastodon < Base
      def name
        "Mastodon"
      end

      def post(text)
        token = Causeway.configuration.mastodon_token
        instance = Causeway.configuration.mastodon_instance || "https://mastodon.social"

        return { error: "Mastodon token not configured." } unless token && !token.empty?

        uri = URI("#{instance}/api/v1/statuses")
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = uri.scheme == "https"

        request = Net::HTTP::Post.new(uri)
        request["Authorization"] = "Bearer #{token}"
        request.set_form_data("status" => text)

        response = http.request(request)
        unless response.is_a?(Net::HTTPSuccess)
          return { error: "Mastodon API error: #{response.code} #{response.body}" }
        end

        data = JSON.parse(response.body)
        { id: data["id"], url: data["url"] }
      end
    end
  end
end
