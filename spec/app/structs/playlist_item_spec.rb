# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Structs::PlaylistItem do
  subject :playlist_item do
    Factory.structs[
      :playlist_item,
      screen_id: 1,
      position: 1,
      repeat_interval: 1,
      repeat_type: "none",
      repeat_days: {},
      last_day_of_month: true,
      start_at: at,
      stop_at: at,
      hidden_at: at
    ]
  end

  let(:at) { Time.new 2025, 1, 1 }

  describe "#cloneable_attributes" do
    it "answers included attributes only" do
      expect(playlist_item.cloneable_attributes).to eq(
        screen_id: 1,
        position: 1,
        repeat_interval: 1,
        repeat_type: "none",
        repeat_days: {},
        last_day_of_month: true,
        start_at: at,
        stop_at: at,
        hidden_at: at
      )
    end
  end

  describe "#hidden?" do
    it "answers true when hidden" do
      expect(playlist_item.hidden?).to be(true)
    end

    it "answers false when not hidden" do
      item = Factory.structs[:playlist_item, hidden_at: nil]
      expect(item.hidden?).to be(false)
    end
  end

  describe "#scheduled?" do
    it "answers true with start" do
      item = Factory.structs[:playlist_item, start_at: at, stop_at: nil, hidden_at: nil]
      expect(item.scheduled?).to be(true)
    end

    it "answers false without start, stop, or hidden" do
      item = Factory.structs[:playlist_item, start_at: nil, stop_at: nil, hidden_at: nil]
      expect(item.scheduled?).to be(false)
    end
  end

  describe "#visible?" do
    it "answers false when hidden" do
      expect(playlist_item.visible?).to be(false)
    end

    it "answers true when started" do
      item = Factory.structs[:playlist_item, start_at: at, stop_at: nil, hidden_at: nil]
      expect(item.visible?(Time.new(2025, 6, 1))).to be(true)
    end
  end
end
