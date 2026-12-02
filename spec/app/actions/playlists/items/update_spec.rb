# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Actions::Playlists::Items::Update, :db do
  subject(:action) { described_class.new }

  describe "#call" do
    let(:item) { Factory[:playlist_item, screen_id: Factory[:screen, :with_image].id] }
    let(:repository) { Terminus::Repositories::PlaylistItem.new }

    let :params do
      {
        id: item.id,
        playlist_id: item.playlist_id,
        playlist_item: {
          screen_id: item.screen_id,
          repeat_type: "week",
          repeat_interval: "1",
          repeat_days: %w[1 5],
          last_day_of_month: "0",
          start_at: "2026-12-01T08:00",
          stop_at: "2026-12-01T12:30",
          hidden: "0"
        }
      }
    end

    it "updates schedule" do
      Rack::MockRequest.new(action).put("", params:)

      expect(repository.find(item.id)).to have_attributes(
        repeat_type: "week",
        repeat_interval: 1,
        repeat_days: [1, 5],
        start_at: Time.new(2026, 12, 1, 8, 0, 0),
        stop_at: Time.new(2026, 12, 1, 12, 30, 0),
        hidden_at: nil
      )
    end

    it "hides item" do
      params[:playlist_item][:hidden] = "1"
      Rack::MockRequest.new(action).put("", params:)

      expect(repository.find(item.id).hidden_at).to be_a(Time)
    end

    it "clears days when none are given" do
      repository.update item.id, repeat_days: [1, 2]
      params[:playlist_item].delete :repeat_days
      Rack::MockRequest.new(action).put("", params:)

      expect(repository.find(item.id).repeat_days).to eq([])
    end

    it "renders errors without saving when schedule is invalid" do
      params[:playlist_item][:stop_at] = "2026-12-01T07:00"
      response = Rack::MockRequest.new(action).put("", params:)

      expect([response.body, repository.find(item.id).start_at]).to match(
        [/must be after start/, nil]
      )
    end

    it "renders errors without saving when screen is blank" do
      params[:playlist_item][:screen_id] = ""
      response = Rack::MockRequest.new(action).put("", params:)

      expect([response.body, repository.find(item.id).start_at]).to match([/must be filled/, nil])
    end

    it "answers unprocessable entity when item is unknown and parameters are invalid" do
      params[:id] = 666
      params[:playlist_item][:screen_id] = ""
      response = Rack::MockRequest.new(action).put("", params:)

      expect(response.status).to eq(422)
    end
  end
end
