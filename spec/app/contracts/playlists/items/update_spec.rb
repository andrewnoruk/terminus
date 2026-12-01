# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Contracts::Playlists::Items::Update do
  subject(:contract) { described_class.new }

  describe "#call" do
    let :attributes do
      {
        id: 1,
        playlist_id: 1,
        playlist_item: {
          screen_id: 1,
          repeat_type: "week",
          repeat_interval: 1,
          repeat_days: %w[1 2],
          last_day_of_month: "0",
          start_at: "2026-12-01T08:00",
          stop_at: "2026-12-01T12:30",
          hidden: "0"
        }
      }
    end

    it "answers success when valid" do
      expect(contract.call(attributes).to_monad).to be_success
    end

    it "answers success with screen only" do
      attributes[:playlist_item] = {screen_id: 1}
      expect(contract.call(attributes).to_monad).to be_success
    end

    it "answers success with blank times" do
      attributes[:playlist_item].merge! repeat_type: "none", start_at: "", stop_at: ""
      expect(contract.call(attributes).to_monad).to be_success
    end

    it "answers failure when stop is before start" do
      attributes[:playlist_item][:stop_at] = "2026-12-01T07:00"

      expect(contract.call(attributes).errors.to_h).to eq(
        playlist_item: {stop_at: ["must be after start"]}
      )
    end

    it "answers failure when repeating without start" do
      attributes[:playlist_item].merge! start_at: "", stop_at: ""

      expect(contract.call(attributes).errors.to_h).to eq(
        playlist_item: {repeat_type: ["must have a start to repeat from"]}
      )
    end

    it "answers failure with invalid repeat type" do
      attributes[:playlist_item][:repeat_type] = "bogus"
      errors = contract.call(attributes).errors.to_h
      expect(errors.dig(:playlist_item, :repeat_type)).not_to be_empty
    end

    it "answers failure with invalid day" do
      attributes[:playlist_item][:repeat_days] = ["7"]
      errors = contract.call(attributes).errors.to_h
      expect(errors.dig(:playlist_item, :repeat_days)).not_to be(nil)
    end
  end
end
