# frozen_string_literal: true

require "spec_helper"

RSpec.describe Causeway::Publishers::Mastodon do
  let(:publisher) { described_class.new }

  before do
    Causeway.configure do |config|
      config.mastodon_token = "fake-token"
      config.mastodon_instance = "https://mastodon.social"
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
end
