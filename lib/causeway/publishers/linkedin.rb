# frozen_string_literal: true

module Causeway
  module Publishers
    # Posts to a LinkedIn personal profile or organization feed.
    class LinkedIn < Base
      API = "https://api.linkedin.com/rest/posts"

      def name
        "LinkedIn"
      end

      def max_length
        3000
      end

      private

      def publish(text, reply_to)
        return { error: "LinkedIn does not support replies." } if reply_to

        token = config.linkedin_token
        author = author_urn

        return { error: "LinkedIn token not configured." } unless present?(token)
        return { error: "LinkedIn person or organization ID not configured." } unless author

        result(create_post(text, author, token))
      end

      def author_urn
        return "urn:li:person:#{config.linkedin_person_id}" if present?(config.linkedin_person_id)

        "urn:li:organization:#{config.linkedin_organization_id}" if present?(config.linkedin_organization_id)
      end

      def create_post(text, author, token)
        body = {
          "author" => author,
          "commentary" => text,
          "visibility" => "PUBLIC",
          "distribution" => { "feedDistribution" => "MAIN_FEED" },
          "lifecycleState" => "PUBLISHED"
        }
        post_json(URI(API), body, "Authorization" => "Bearer #{token}",
                                  "LinkedIn-Version" => config.linkedin_api_version,
                                  "X-Restli-Protocol-Version" => "2.0.0")
      end

      def result(response)
        if %w[401 403].include?(response.code)
          { error: "LinkedIn token expired or invalid: #{response.code} #{response.body}" }
        elsif success?(response)
          post_id = response["x-restli-id"]
          { id: post_id, url: "https://www.linkedin.com/feed/update/#{post_id}" }
        else
          api_error(response)
        end
      end
    end
  end
end
