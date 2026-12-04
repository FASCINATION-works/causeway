# frozen_string_literal: true

require "spec_helper"

RSpec.describe Causeway do
  before { Causeway.reset! }
  after { Causeway.reset! }

  describe ".compose" do
    it "fills the default template, turning tags into hashtags" do
      text = described_class.compose(description: "A post", url: "https://example.com", tags: "ruby rack")

      expect(text).to eq("A post\n\nhttps://example.com\n\n#ruby #rack")
    end

    it "adds the configured extra tags" do
      Causeway.configure { |config| config.extra_tags = ["blog"] }

      expect(described_class.compose(description: "A post", tags: ["ruby"])).to eq("A post\n\n#ruby #blog")
    end

    it "uses a given template" do
      expect(described_class.compose(url: "https://example.com", template: "New post: {url}"))
        .to eq("New post: https://example.com")
    end
  end

  describe ".publishers" do
    it "builds the configured publishers in order" do
      Causeway.configure { |config| config.publishers = %i[threads mastodon] }

      expect(described_class.publishers.map(&:class))
        .to eq([Causeway::Publishers::Threads, Causeway::Publishers::Mastodon])
    end
  end

  describe ".post" do
    before do
      Causeway.configure do |config|
        config.publishers = %i[mastodon linkedin]
        config.mastodon_token = "fake-token"
        config.mastodon_max_length = 10
      end
    end

    before { stub_request(:get, "https://mastodon.social/api/v2/instance").to_return(status: 404) }

    let!(:mastodon) do
      stub_request(:post, "https://mastodon.social/api/v1/statuses")
        .with(body: { "status" => "aaaaaaaaa…", "in_reply_to_id" => "123" })
        .to_return(body: { id: "124", url: "https://mastodon.social/@user/124" }.to_json)
    end

    it "posts truncated text to each publisher, replying where asked, and returns the results by key" do
      results = described_class.post("a" * 20, reply_to: { mastodon: "123" })

      expect(mastodon).to have_been_requested
      expect(results).to eq(
        mastodon: { id: "124", url: "https://mastodon.social/@user/124" },
        linkedin: { error: "LinkedIn token not configured." }
      )
    end

    it "yields each publisher and result" do
      yielded = []
      described_class.post("a" * 20, reply_to: { mastodon: "123" }) do |publisher, result|
        yielded << [publisher.key, result.keys]
      end

      expect(yielded).to eq([[:mastodon, %i[id url]], [:linkedin, [:error]]])
    end

    it "skips the given publishers" do
      expect(described_class.post("Hello", skip: %i[mastodon linkedin])).to eq({})
    end

    it "does not truncate when truncation is off" do
      Causeway.configure { |config| config.truncate = false }

      expect(described_class.post("a" * 20, skip: [:linkedin])[:mastodon][:error]).to include("too long")
    end
  end
end
