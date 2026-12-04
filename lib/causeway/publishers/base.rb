# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Causeway
  module Publishers
    # Interface and shared helpers for all publishers.
    class Base
      # A footer line is blank, or contains a link or a hashtag.
      FOOTER_LINE = %r{\A\s*\z|https?://|(?<=\s|^)#\w+}
      ELLIPSIS = "…"

      def name
        raise NotImplementedError
      end

      # The publisher's key in Causeway.configuration.publishers, e.g. :mastodon.
      def key
        self.class.name.split("::").last.downcase.to_sym
      end

      # Maximum post length, as measured by #text_length.
      def max_length
        raise NotImplementedError
      end

      # The length of text as the service counts it.
      def text_length(text)
        text.grapheme_clusters.size
      end

      # Shortens text to fit #max_length. The footer (the trailing lines that are blank or contain links or hashtags)
      # is kept, and the text above it is cut. Without a footer that fits, the whole text is cut.
      def truncate(text)
        return text if text_length(text) <= max_length

        body, footer = split_footer(text)
        allowed = max_length - text_length(footer) - "#{ELLIPSIS}\n\n".size
        return "#{cut(text, max_length - ELLIPSIS.size)}#{ELLIPSIS}" if footer.empty? || allowed <= 0

        "#{cut(body, allowed)}#{ELLIPSIS}\n\n#{footer}"
      end

      # Posts text, as a reply to the post with the reply_to id if given.
      # Returns { id:, url: } on success, { error: } on failure.
      def post(text, reply_to: nil)
        length = text_length(text)
        return { error: "#{name} post is too long (#{length}/#{max_length})." } if length > max_length

        publish(text, reply_to)
      end

      private

      def publish(text, reply_to)
        raise NotImplementedError
      end

      def split_footer(text)
        lines = text.lines
        last_body_line = lines.rindex { |line| !line.match?(FOOTER_LINE) }
        footer_start = last_body_line ? last_body_line + 1 : lines.size - 1
        [lines[0...footer_start].join, lines[footer_start..].join.strip]
      end

      def cut(text, length)
        text.grapheme_clusters.take(length).join.strip
      end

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

      def get(uri, headers = {})
        request = Net::HTTP::Get.new(uri)
        headers.each { |key, value| request[key] = value }
        perform(uri, request)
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
