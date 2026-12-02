# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Contracts::API::Playlists::Patch do
  subject(:contract) { described_class.new }

  describe "#call" do
    let :attributes do
      {
        id: 1,
        playlist: {
          name: "test",
          label: "Test",
          items: [
            {screen_id: 1},
            {
              screen_id: 2,
              repeat_type: "day",
              start_at: "2026-12-01T05:00:00",
              stop_at: "2026-12-01T09:30:00"
            }
          ]
        }
      }
    end

    it "answers success when valid" do
      expect(contract.call(attributes).to_monad).to be_success
    end

    it "answers success without items" do
      attributes[:playlist].delete :items
      expect(contract.call(attributes).to_monad).to be_success
    end

    it "answers success with empty items" do
      attributes[:playlist][:items] = []
      expect(contract.call(attributes).to_monad).to be_success
    end

    it "answers failure for item which stops before start" do
      attributes[:playlist][:items][1][:stop_at] = "2026-12-01T04:00:00"

      expect(contract.call(attributes).errors.to_h).to eq(
        playlist: {items: {1 => {stop_at: ["must be after start"]}}}
      )
    end

    it "answers failure for item which repeats without start" do
      attributes[:playlist][:items][1].delete :start_at

      expect(contract.call(attributes).errors.to_h).to eq(
        playlist: {items: {1 => {repeat_type: ["must have a start to repeat from"]}}}
      )
    end

    it "answers failure for item without screen" do
      attributes[:playlist][:items][0].delete :screen_id
      errors = contract.call(attributes).errors.to_h
      expect(errors.dig(:playlist, :items, 0)).to have_key(:screen_id)
    end
  end
end
