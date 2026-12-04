# frozen_string_literal: true

module Causeway
  module Publishers
    # Posts to Bluesky using an app password, adding link and hashtag facets.
    class Bluesky < Base
      API = "https://bsky.social"

      def name
        "Bluesky"
      end

      def max_length
        300
      end

      private

      def publish(text, reply_to)
        handle = config.bluesky_handle
        app_password = config.bluesky_app_password

        return { error: "Bluesky handle not configured." } unless present?(handle)
        return { error: "Bluesky app password not configured." } unless present?(app_password)

        session = create_session(handle, app_password)
        return session if session[:error]

        reply = reply_to && reply_ref(session, reply_to)
        return reply if reply&.key?(:error)

        create_post(text, handle, session, reply)
      end

      # The reply refs for a reply to the post at uri: its parent is that post, and its root is that post's root (or
      # the post itself, if it isn't a reply).
      def reply_ref(session, uri)
        repo, collection, rkey = uri.delete_prefix("at://").split("/")
        query = URI.encode_www_form(repo: repo, collection: collection, rkey: rkey)
        response = get(URI("#{API}/xrpc/com.atproto.repo.getRecord?#{query}"),
                       "Authorization" => "Bearer #{session[:access_jwt]}")
        return { error: "Bluesky reply target not found: #{response.code} #{response.body}" } unless success?(response)

        data = JSON.parse(response.body)
        parent = { "uri" => data["uri"], "cid" => data["cid"] }
        { "root" => data.dig("value", "reply", "root") || parent, "parent" => parent }
      end

      def create_session(handle, app_password)
        uri = URI("#{API}/xrpc/com.atproto.server.createSession")
        response = post_json(uri, { "identifier" => handle, "password" => app_password })

        return { error: "Bluesky auth failed: #{response.code} #{response.body}" } unless success?(response)

        data = JSON.parse(response.body)
        { did: data["did"], access_jwt: data["accessJwt"] }
      end

      def create_post(text, handle, session, reply)
        uri = URI("#{API}/xrpc/com.atproto.repo.createRecord")
        body = { "repo" => session[:did], "collection" => "app.bsky.feed.post", "record" => build_record(text, reply) }
        response = post_json(uri, body, "Authorization" => "Bearer #{session[:access_jwt]}")

        return api_error(response) unless success?(response)

        data = JSON.parse(response.body)
        rkey = data["uri"].split("/").last
        { id: data["uri"], url: "https://bsky.app/profile/#{handle}/post/#{rkey}" }
      end

      def build_record(text, reply)
        record = {
          "$type" => "app.bsky.feed.post",
          "text" => text,
          "createdAt" => Time.now.utc.strftime("%Y-%m-%dT%H:%M:%S.%3NZ")
        }
        facets = detect_facets(text)
        record["facets"] = facets unless facets.empty?
        record["reply"] = reply if reply
        record
      end

      def detect_facets(text)
        link_facets(text) + tag_facets(text)
      end

      def link_facets(text)
        matches(text, %r{https?://[^\s)]+}).map do |match|
          facet(text, match, { "$type" => "app.bsky.richtext.facet#link", "uri" => match[0] })
        end
      end

      def tag_facets(text)
        matches(text, /(?<=\s|^)#(\w+)/).map do |match|
          facet(text, match, { "$type" => "app.bsky.richtext.facet#tag", "tag" => match[1] })
        end
      end

      def matches(text, pattern)
        text.to_enum(:scan, pattern).map { Regexp.last_match }
      end

      def facet(text, match, feature)
        byte_start = text[0...match.begin(0)].bytesize
        {
          "index" => { "byteStart" => byte_start, "byteEnd" => byte_start + match[0].bytesize },
          "features" => [feature]
        }
      end
    end
  end
end
