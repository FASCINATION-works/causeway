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

  it "counts graphemes" do
    expect(publisher.text_length("👍🏽")).to eq(1)
  end

  it "rejects text over 300 graphemes" do
    expect(publisher.post("a" * 301)[:error]).to eq("Bluesky post is too long (301/300).")
  end

  describe "replies" do
    let(:parent_uri) { "at://did:plc:123/app.bsky.feed.post/p1" }

    before do
      stub_request(:post, "https://bsky.social/xrpc/com.atproto.server.createSession")
        .to_return(body: { did: "did:plc:123", accessJwt: "fake-jwt" }.to_json)
    end

    def stub_parent(value)
      stub_request(:get, "https://bsky.social/xrpc/com.atproto.repo.getRecord")
        .with(query: { repo: "did:plc:123", collection: "app.bsky.feed.post", rkey: "p1" })
        .to_return(body: { uri: parent_uri, cid: "cid-p1", value: value }.to_json)
    end

    def stub_reply(reply)
      stub_request(:post, "https://bsky.social/xrpc/com.atproto.repo.createRecord")
        .with { |request| JSON.parse(request.body).dig("record", "reply") == JSON.parse(reply.to_json) }
        .to_return(body: { uri: "at://did:plc:123/app.bsky.feed.post/r1" }.to_json)
    end

    it "uses the parent as the root when the parent is not a reply" do
      stub_parent({ text: "Original" })
      parent = { uri: parent_uri, cid: "cid-p1" }
      reply = stub_reply({ root: parent, parent: parent })

      publisher.post("Reply", reply_to: parent_uri)

      expect(reply).to have_been_requested
    end

    it "keeps the parent's root when the parent is itself a reply" do
      root = { uri: "at://did:plc:123/app.bsky.feed.post/r0", cid: "cid-r0" }
      stub_parent({ text: "Middle", reply: { root: root, parent: root } })
      reply = stub_reply({ root: root, parent: { uri: parent_uri, cid: "cid-p1" } })

      publisher.post("Reply", reply_to: parent_uri)

      expect(reply).to have_been_requested
    end

    it "reports a reply target that can't be found" do
      stub_request(:get, /getRecord/).to_return(status: 400, body: "not found")

      expect(publisher.post("Reply", reply_to: parent_uri)[:error]).to include("reply target not found")
    end
  end
end
