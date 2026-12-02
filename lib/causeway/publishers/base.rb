# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Causeway
  module Publishers
    # Interface and shared HTTP helpers for all publishers.
    class Base
      def name
        raise NotImplementedError
      end

      # Returns { id:, url: } on success, { error: } on failure
      def post(text)
        raise NotImplementedError
      end

      private

      def config
        Causeway.configuration
      end

      def present?(value)
        !value.nil? && !value.empty?
      end

      def success?(response)
        response.is_a?(Net::HTTPSuccess)
      end

      def api_error(response)
        { error: "#{name} API error: #{response.code} #{response.body}" }
      end

      def post_json(uri, body, headers = {})
        request = Net::HTTP::Post.new(uri)
        request["Content-Type"] = "application/json"
        headers.each { |key, value| request[key] = value }
        request.body = JSON.generate(body)
        perform(uri, request)
      end

      def perform(uri, request)
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = uri.scheme == "https"
        http.request(request)
      end
    end
  end
end
