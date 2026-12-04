# frozen_string_literal: true

require "spec_helper"

RSpec.describe Causeway::Configuration do
  before { Causeway.reset! }
  after { Causeway.reset! }

  it "returns plain values as-is" do
    Causeway.configure { |c| c.bluesky_handle = "me.bsky.social" }

    expect(Causeway.configuration.bluesky_handle).to eq("me.bsky.social")
  end

  it "defaults the Mastodon instance" do
    expect(Causeway.configuration.mastodon_instance).to eq("https://mastodon.social")
  end

  it "defaults the LinkedIn API version" do
    expect(Causeway.configuration.linkedin_api_version).to eq("202608")
  end

  it "leaves the Mastodon maximum length to the instance by default" do
    expect(Causeway.configuration.mastodon_max_length).to be_nil
  end

  it "defaults the Threads status checks" do
    expect(Causeway.configuration.threads_status_interval).to eq(5)
    expect(Causeway.configuration.threads_status_attempts).to eq(6)
  end

  it "resolves a callable when the secret is read, not when it is configured" do
    calls = 0
    Causeway.configure do |c|
      c.mastodon_token = lambda do
        calls += 1
        "token-#{calls}"
      end
    end

    expect(calls).to eq(0)
    expect(Causeway.configuration.mastodon_token).to eq("token-1")
    expect(calls).to eq(1)
  end

  it "accepts a method object" do
    fetcher = Object.new
    def fetcher.app_password = "hunter2"

    Causeway.configure { |c| c.bluesky_app_password = fetcher.method(:app_password) }

    expect(Causeway.configuration.bluesky_app_password).to eq("hunter2")
  end

  it "re-reads the callable on each access so rotated secrets are picked up" do
    values = %w[first second]
    Causeway.configure { |c| c.bluesky_handle = -> { values.shift } }

    expect(Causeway.configuration.bluesky_handle).to eq("first")
    expect(Causeway.configuration.bluesky_handle).to eq("second")
  end
end
