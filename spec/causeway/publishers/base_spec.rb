# frozen_string_literal: true

require "spec_helper"

RSpec.describe Causeway::Publishers::Base do
  # Bluesky's 300 grapheme limit, with Base's length counting and truncation.
  let(:publisher) { Causeway::Publishers::Bluesky.new }
  let(:footer) { "https://example.com/post\n\n#ruby #blog" }

  it "derives the key from the class name" do
    expect(Causeway::Publishers::LinkedIn.new.key).to eq(:linkedin)
  end

  describe "#truncate" do
    it "leaves text that fits unchanged" do
      expect(publisher.truncate("Short\n\n#{footer}")).to eq("Short\n\n#{footer}")
    end

    it "cuts the body and keeps the footer" do
      text = publisher.truncate("#{"a" * 400}\n\n#{footer}")

      expect(text).to eq("#{"a" * (300 - footer.size - 3)}…\n\n#{footer}")
      expect(publisher.text_length(text)).to eq(300)
    end

    it "cuts the whole text when there is no footer" do
      expect(publisher.truncate("a" * 400)).to eq("#{"a" * 299}…")
    end

    it "cuts the whole text when the footer alone is too long" do
      text = publisher.truncate("Intro\n\nhttps://example.com/#{"x" * 300}")

      expect(publisher.text_length(text)).to eq(300)
      expect(text).to start_with("Intro").and end_with("…")
    end
  end
end
