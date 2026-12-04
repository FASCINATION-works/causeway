# frozen_string_literal: true

module Causeway
  module Publishers
    # Posts to Threads: creates a text container, waits for it to be ready, publishes it, then looks up its link.
    class Threads < Base
      API = "https://graph.threads.com/v1.0"

      class Failure < StandardError; end

      def name
        "Threads"
      end

      def max_length
        500
      end

      private

      def publish(text, reply_to)
        return { error: "Threads token not configured." } unless present?(config.threads_token)
        return { error: "Threads user ID not configured." } unless present?(config.threads_user_id)

        container_id = create_container(text, reply_to)
        wait_until_ready(container_id)
        media_id = publish_container(container_id)
        { id: media_id, url: permalink(media_id) }
      rescue Failure => e
        { error: e.message }
      end

      def create_container(text, reply_to)
        params = { media_type: "TEXT", text: text }
        params[:reply_to_id] = reply_to if reply_to
        request(:post, "#{config.threads_user_id}/threads", params)["id"]
      end

      def publish_container(container_id)
        request(:post, "#{config.threads_user_id}/threads_publish", creation_id: container_id)["id"]
      end

      def permalink(media_id)
        request(:get, media_id, fields: "permalink")["permalink"]
      end

      def wait_until_ready(container_id)
        data = container_status(container_id)
        (config.threads_status_attempts - 1).times do
          break unless data["status"] == "IN_PROGRESS"

          sleep(config.threads_status_interval)
          data = container_status(container_id)
        end
        raise Failure, container_error(data) unless data["status"] == "FINISHED"
      end

      def container_status(container_id)
        request(:get, container_id, fields: "status,error_message")
      end

      def container_error(data)
        if data["status"] == "IN_PROGRESS"
          "Threads container not ready after #{config.threads_status_attempts} checks."
        else
          "Threads container #{data["status"]}: #{data["error_message"]}"
        end
      end

      def request(method, path, params)
        uri = URI("#{API}/#{path}")
        uri.query = URI.encode_www_form(params.merge(access_token: config.threads_token))
        request = method == :get ? Net::HTTP::Get.new(uri) : Net::HTTP::Post.new(uri)
        response = perform(uri, request)
        raise Failure, api_error(response)[:error] unless success?(response)

        JSON.parse(response.body)
      end
    end
  end
end
