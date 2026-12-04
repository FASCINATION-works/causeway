# frozen_string_literal: true

require "spec_helper"

RSpec.describe Causeway::Publishers::LinkedIn do
  let(:publisher) { described_class.new }

  before { Causeway.reset! }
  after { Causeway.reset! }

  describe "#post" do
    before do
      Causeway.configure do |config|
        config.linkedin_token = "fake-token"
        config.linkedin_organization_id = "98765"
      end
    end

    it "posts to the organization feed and returns id and url" do
      stub_request(:post, "https://api.linkedin.com/rest/posts")
        .with(
          body: {
            author: "urn:li:organization:98765",
            commentary: "Hello LinkedIn",
            visibility: "PUBLIC",
            distribution: { feedDistribution: "MAIN_FEED" },
            lifecycleState: "PUBLISHED"
          }.to_json,
          headers: {
            "Authorization" => "Bearer fake-token",
            "Content-Type" => "application/json",
            "LinkedIn-Version" => "202608",
            "X-Restli-Protocol-Version" => "2.0.0"
          }
        )
        .to_return(status: 201, headers: { "x-restli-id" => "urn:li:share:42" })

      result = publisher.post("Hello LinkedIn")

      expect(result).to eq(
        id: "urn:li:share:42",
        url: "https://www.linkedin.com/feed/update/urn:li:share:42"
      )
    end

    it "reports an expired token" do
      stub_request(:post, "https://api.linkedin.com/rest/posts")
        .to_return(status: 401, body: "expired")

      expect(publisher.post("Hello")[:error]).to include("expired or invalid")
    end

    it "reports an API error" do
      stub_request(:post, "https://api.linkedin.com/rest/posts")
        .to_return(status: 400, body: "bad request")

      expect(publisher.post("Hello")[:error]).to include("LinkedIn API error: 400")
    end

    it "sends a configured API version" do
      Causeway.configure { |config| config.linkedin_api_version = "202508" }

      stub = stub_request(:post, "https://api.linkedin.com/rest/posts")
             .with(headers: { "LinkedIn-Version" => "202508" })
             .to_return(status: 201, headers: { "x-restli-id" => "urn:li:share:1" })

      publisher.post("Hello")

      expect(stub).to have_been_requested
    end

    it "posts as a person when a person ID is configured" do
      Causeway.configure { |config| config.linkedin_person_id = "abc123" }

      stub = stub_request(:post, "https://api.linkedin.com/rest/posts")
             .with(body: hash_including(author: "urn:li:person:abc123"))
             .to_return(status: 201, headers: { "x-restli-id" => "urn:li:share:1" })

      publisher.post("Hello")

      expect(stub).to have_been_requested
    end
  end

  it "does not call the API without a token" do
    Causeway.configure { |config| config.linkedin_organization_id = "98765" }

    expect(publisher.post("Hello")).to eq({ error: "LinkedIn token not configured." })
  end

  it "does not call the API without a person or organization ID" do
    Causeway.configure { |config| config.linkedin_token = "fake-token" }

    expect(publisher.post("Hello")).to eq({ error: "LinkedIn person or organization ID not configured." })
  end

  it "rejects text over 3000 characters" do
    expect(publisher.post("a" * 3001)[:error]).to eq("LinkedIn post is too long (3001/3000).")
  end

  it "does not support replies" do
    expect(publisher.post("Hello", reply_to: "urn:li:share:1")).to eq({ error: "LinkedIn does not support replies." })
  end
end
