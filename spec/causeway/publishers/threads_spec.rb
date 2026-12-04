# frozen_string_literal: true

require "spec_helper"

RSpec.describe Causeway::Publishers::Threads do
  let(:publisher) { described_class.new }
  let(:api) { "https://graph.threads.com/v1.0" }

  before { Causeway.reset! }
  after { Causeway.reset! }

  describe "#post" do
    before do
      Causeway.configure do |config|
        config.threads_token = "fake-token"
        config.threads_user_id = "111"
        config.threads_status_interval = 0
        config.threads_status_attempts = 2
      end
    end

    def stub_create
      stub_request(:post, "#{api}/111/threads")
        .with(query: { media_type: "TEXT", text: "Hello Threads", access_token: "fake-token" })
        .to_return(body: { id: "c1" }.to_json)
    end

    def stub_status(*statuses)
      stub_request(:get, "#{api}/c1")
        .with(query: { fields: "status,error_message", access_token: "fake-token" })
        .to_return(*statuses.map { |status| { body: status.to_json } })
    end

    def stub_publish
      stub_request(:post, "#{api}/111/threads_publish")
        .with(query: { creation_id: "c1", access_token: "fake-token" })
        .to_return(body: { id: "m1" }.to_json)
    end

    def stub_permalink
      stub_request(:get, "#{api}/m1")
        .with(query: { fields: "permalink", access_token: "fake-token" })
        .to_return(body: { permalink: "https://www.threads.com/@me/post/abc" }.to_json)
    end

    it "creates, publishes, and returns the id and permalink" do
      stub_create
      stub_status({ status: "FINISHED" })
      stub_publish
      stub_permalink

      expect(publisher.post("Hello Threads")).to eq(id: "m1", url: "https://www.threads.com/@me/post/abc")
    end

    it "checks the status again while the container is in progress" do
      stub_create
      status = stub_status({ status: "IN_PROGRESS" }, { status: "FINISHED" })
      stub_publish
      stub_permalink

      publisher.post("Hello Threads")

      expect(status).to have_been_requested.twice
    end

    it "reports a container that never finishes" do
      stub_create
      stub_status({ status: "IN_PROGRESS" })

      expect(publisher.post("Hello Threads")[:error]).to eq("Threads container not ready after 2 checks.")
    end

    it "reports a failed container" do
      stub_create
      stub_status({ status: "ERROR", error_message: "boom" })

      expect(publisher.post("Hello Threads")[:error]).to eq("Threads container ERROR: boom")
    end

    it "reports an API error" do
      stub_request(:post, "#{api}/111/threads").with(query: hash_including({}))
                                               .to_return(status: 400, body: "bad request")

      expect(publisher.post("Hello Threads")[:error]).to eq("Threads API error: 400 bad request")
    end

    it "replies with reply_to_id" do
      create = stub_request(:post, "#{api}/111/threads")
               .with(query: hash_including(reply_to_id: "m0"))
               .to_return(body: { id: "c1" }.to_json)
      stub_status({ status: "FINISHED" })
      stub_publish
      stub_permalink

      publisher.post("Hello Threads", reply_to: "m0")

      expect(create).to have_been_requested
    end

    it "rejects text over 500 characters" do
      expect(publisher.post("a" * 501)[:error]).to eq("Threads post is too long (501/500).")
    end
  end

  it "does not call the API without a token" do
    Causeway.configure { |config| config.threads_user_id = "111" }

    expect(publisher.post("Hello")).to eq({ error: "Threads token not configured." })
  end

  it "does not call the API without a user ID" do
    Causeway.configure { |config| config.threads_token = "fake-token" }

    expect(publisher.post("Hello")).to eq({ error: "Threads user ID not configured." })
  end
end
