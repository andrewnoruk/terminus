# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Aspects::Playlists::Items::Normalizer do
  subject(:normalizer) { described_class.new clock: }

  let(:clock) { class_double Time, now: Time.new(2026, 12, 1, 8, 0, 0) }

  describe "#call" do
    it "answers known attributes only" do
      expect(normalizer.call({screen_id: 1, bogus: true})).to eq(screen_id: 1)
    end

    it "answers schedule times as local wall clock times" do
      attributes = normalizer.call(
        {screen_id: 1, start_at: DateTime.parse("2026-12-01T05:00:00+09:00")}
      )
      expect(attributes[:start_at]).to eq(Time.new(2026, 12, 1, 5, 0, 0))
    end

    it "answers nil times" do
      expect(normalizer.call({screen_id: 1, stop_at: nil})).to eq(screen_id: 1, stop_at: nil)
    end

    it "answers empty days when nil" do
      expect(normalizer.call({screen_id: 1, repeat_days: nil})).to eq(screen_id: 1, repeat_days: [])
    end

    it "answers current time when hidden" do
      expect(normalizer.call({screen_id: 1, hidden: true})).to eq(
        screen_id: 1,
        hidden_at: Time.new(2026, 12, 1, 8, 0, 0)
      )
    end

    it "answers original hidden time when already hidden" do
      at = Time.new 2026, 1, 1, 0, 0, 0
      record = Struct.new(:hidden_at).new at

      expect(normalizer.call({screen_id: 1, hidden: true}, record:)).to eq(
        screen_id: 1,
        hidden_at: at
      )
    end

    it "answers nil hidden time when not hidden" do
      expect(normalizer.call({screen_id: 1, hidden: false})).to eq(screen_id: 1, hidden_at: nil)
    end
  end
end
