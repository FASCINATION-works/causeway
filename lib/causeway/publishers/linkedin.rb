# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Causeway
  module Publishers
    class LinkedIn < Base
      API = "https://api.linkedin.com/rest/posts"

      def name
        "LinkedIn"
      end

      def post(text)
        token = Causeway.configuration.linkedin_token
        author = author_urn

        return { error: "LinkedIn token not configured." } unless token && !token.empty?
        return { error: "LinkedIn person or organization ID not configured." } unless author

        body = {
          "author" => author,
          "commentary" => text,
          "visibility" => "PUBLIC",
          "distribution" => { "feedDistribution" => "MAIN_FEED" },
          "lifecycleState" => "PUBLISHED"
        }

        uri = URI(API)
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = true

        request = Net::HTTP::Post.new(uri)
        request["Authorization"] = "Bearer #{token}"
        request["Content-Type"] = "application/json"
        request["LinkedIn-Version"] = Causeway.configuration.linkedin_api_version
        request["X-Restli-Protocol-Version"] = "2.0.0"
        request.body = JSON.generate(body)

        response = http.request(request)

        if %w[401 403].include?(response.code)
          return { error: "LinkedIn token expired or invalid: #{response.code} #{response.body}" }
        end

        unless response.is_a?(Net::HTTPSuccess)
          return { error: "LinkedIn API error: #{response.code} #{response.body}" }
        end

        post_id = response["x-restli-id"]
        { id: post_id, url: "https://www.linkedin.com/feed/update/#{post_id}" }
      end

      private

      def author_urn
        person_id = Causeway.configuration.linkedin_person_id
        return "urn:li:person:#{person_id}" if person_id && !person_id.empty?

        org_id = Causeway.configuration.linkedin_organization_id
        "urn:li:organization:#{org_id}" if org_id && !org_id.empty?
      end
    end
  end
end
