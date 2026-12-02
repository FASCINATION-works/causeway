# frozen_string_literal: true

require "spec_helper"

RSpec.describe Causeway::Publishers::Bluesky do
  let(:publisher) { described_class.new }

  before do
    Causeway.configure do |config|
      config.bluesky_handle = "test.bsky.social"
      config.bluesky_app_password = "fake-password"
    end
  end

  describe "#post" do
    it "posts a status to Bluesky and returns id and url" do
      # Mock createSession
      stub_request(:post, "https://bsky.social/xrpc/com.atproto.server.createSession")
        .with(
          body: { identifier: "test.bsky.social", password: "fake-password" }.to_json,
          headers: { "Content-Type" => "application/json" }
        )
        .to_return(
          status: 200,
          body: { did: "did:plc:123", accessJwt: "fake-jwt" }.to_json
        )

      # Mock createRecord
      stub_request(:post, "https://bsky.social/xrpc/com.atproto.repo.createRecord")
        .with(
          headers: { "Authorization" => "Bearer fake-jwt", "Content-Type" => "application/json" }
        )
        .to_return(
          status: 200,
          body: { uri: "at://did:plc:123/app.bsky.feed.post/456" }.to_json
        )

      result = publisher.post("Hello Bluesky")
      expect(result).to eq({ id: "at://did:plc:123/app.bsky.feed.post/456",
                             url: "https://bsky.app/profile/test.bsky.social/post/456" })
    end
  end

  describe "#detect_facets" do
    def facets_for(text)
      publisher.send(:detect_facets, text)
    end

    def facets_of_type(text, type)
      facets_for(text).select { |facet| facet["features"].first["$type"].include?(type) }
    end

    it "detects a link facet" do
      links = facets_of_type("Check this out\n\nhttps://example.com/post\n\n#test", "link")

      expect(links.length).to eq(1)
      expect(links.first["features"].first["uri"]).to eq("https://example.com/post")
    end

    it "does not swallow a trailing paren into the link" do
      links = facets_of_type("See (https://example.com/path) for details", "link")

      expect(links.first["features"].first["uri"]).to eq("https://example.com/path")
    end

    it "detects a tag facet per hashtag" do
      tags = facets_of_type("Hello world #fascinating #blog", "tag")

      expect(tags.map { |facet| facet["features"].first["tag"] }).to eq(%w[fascinating blog])
    end

    it "indexes the hashtag by byte offset" do
      text = "Hello #test"
      index = facets_for(text).first["index"]

      expect(text.byteslice(index["byteStart"]...index["byteEnd"])).to eq("#test")
    end

    it "indexes the hashtag by byte offset past a multibyte character" do
      text = "Héllo #test"
      index = facets_for(text).first["index"]

      expect(text.byteslice(index["byteStart"]...index["byteEnd"])).to eq("#test")
    end
  end
end
