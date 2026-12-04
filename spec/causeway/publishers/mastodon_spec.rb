# frozen_string_literal: true

require "spec_helper"

RSpec.describe Causeway::Publishers::Mastodon do
  let(:publisher) { described_class.new }

  after { Causeway.reset! }

  let!(:instance) do
    stub_request(:get, "https://mastodon.social/api/v2/instance")
      .to_return(body: { configuration: { statuses: { max_characters: 1000,
                                                      characters_reserved_per_url: 30 } } }.to_json)
  end

  before do
    Causeway.configure do |config|
      config.mastodon_token = "fake-token"
      config.mastodon_instance = "https://mastodon.social"
    end
  end

  describe "limits" do
    it "uses the instance's limits, fetching them once" do
      expect(publisher.max_length).to eq(1000)
      expect(publisher.text_length("See https://example.com/a/long/path")).to eq(34)
      expect(instance).to have_been_requested.once
    end

    it "prefers a configured maximum length" do
      Causeway.configure { |config| config.mastodon_max_length = 10 }

      expect(publisher.max_length).to eq(10)
    end

    it "falls back to Mastodon's defaults when the instance doesn't report its limits" do
      stub_request(:get, "https://mastodon.social/api/v2/instance").to_return(status: 404)

      expect(publisher.max_length).to eq(500)
      expect(publisher.text_length("See https://example.com/a/long/path")).to eq(27)
    end
  end

  describe "#post" do
    it "posts a status to Mastodon and returns id and url" do
      stub_request(:post, "https://mastodon.social/api/v1/statuses")
        .with(
          body: { "status" => "Hello Mastodon" },
          headers: { "Authorization" => "Bearer fake-token" }
        )
        .to_return(
          status: 200,
          body: { id: "123", url: "https://mastodon.social/@user/123" }.to_json
        )

      result = publisher.post("Hello Mastodon")
      expect(result).to eq({ id: "123", url: "https://mastodon.social/@user/123" })
    end
  end

  it "rejects text over the configured maximum length" do
    Causeway.configure { |config| config.mastodon_max_length = 10 }

    expect(publisher.post("a" * 11)[:error]).to eq("Mastodon post is too long (11/10).")
  end

  it "replies with in_reply_to_id" do
    stub = stub_request(:post, "https://mastodon.social/api/v1/statuses")
           .with(body: { "status" => "Reply", "in_reply_to_id" => "123" })
           .to_return(body: { id: "124", url: "https://mastodon.social/@user/124" }.to_json)

    publisher.post("Reply", reply_to: "123")

    expect(stub).to have_been_requested
  end

  it "truncates counting each link as the instance's URL length" do
    Causeway.configure { |config| config.mastodon_max_length = 40 }
    text = "#{"a" * 30}\n\nhttps://example.com/#{"x" * 50}"

    expect(publisher.truncate(text)).to eq("#{"a" * 7}…\n\nhttps://example.com/#{"x" * 50}")
  end
end
