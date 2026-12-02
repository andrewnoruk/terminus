# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Actions::Playlists::Items::Update, :db do
  subject(:action) { described_class.new }

  describe "#call" do
    let(:item) { Factory[:playlist_item, screen_id: Factory[:screen, :with_image].id] }
    let(:screen) { Factory[:screen, :with_image] }
    let(:repository) { Terminus::Repositories::PlaylistItem.new }

    let :params do
      {
        id: item.id,
        playlist_id: item.playlist_id,
        playlist_item: {screen_id: screen.id}
      }
    end

    it "updates screen" do
      Rack::MockRequest.new(action).put("", params:)
      expect(repository.find(item.id).screen_id).to eq(screen.id)
    end

    it "renders errors without saving when screen is blank" do
      params[:playlist_item][:screen_id] = ""
      response = Rack::MockRequest.new(action).put("", params:)

      expect([response.body, repository.find(item.id).screen_id]).to match(
        [/must be filled/, item.screen_id]
      )
    end

    it "answers unprocessable entity when item is unknown and parameters are invalid" do
      params[:id] = 666
      params[:playlist_item][:screen_id] = ""
      response = Rack::MockRequest.new(action).put("", params:)

      expect(response.status).to eq(422)
    end
  end
end
