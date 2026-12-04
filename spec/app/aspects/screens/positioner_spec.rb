# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Aspects::Screens::Positioner, :db do
  subject(:positioner) { described_class.new }

  include_context "with application dependencies"

  describe "#call" do
    let :device do
      Terminus::Aspects::Devices::Creator.new.call(model_id: Factory[:model].id).value!
    end

    let(:playlist_repository) { Terminus::Repositories::Playlist.new }
    let(:item_repository) { Terminus::Repositories::PlaylistItem.new }

    it "answers current screen when playlist has single item" do
      expect(positioner.call(device).success).to have_attributes(label: /Welcome/)
    end

    it "answers current screen when command is current" do
      expect(positioner.call(device, command: :current).success).to have_attributes(
        label: /Welcome/
      )
    end

    it "answers next screen when current screen isn't last" do
      Factory[
        :playlist_item,
        playlist_id: device.playlist_id,
        screen_id: Factory[:screen, label: "Test"].id,
        position: 2
      ]

      expect(positioner.call(device).success).to have_attributes(label: "Test")
    end

    it "answers first screen when current screen is last screen" do
      screen = Factory[:screen, label: "Test"]

      item = Factory[
        :playlist_item,
        playlist_id: device.playlist_id,
        screen_id: screen.id,
        position: 2
      ]

      playlist_repository.update device.playlist_id, current_item_id: item.id

      expect(positioner.call(device).success).to have_attributes(label: /Welcome/)
    end

    it "answers last screen when current screen is last screen" do
      screen = Factory[:screen, label: "Test"]

      item = Factory[
        :playlist_item,
        playlist_id: device.playlist_id,
        screen_id: screen.id,
        position: 2
      ]

      playlist_repository.update device.playlist_id, current_item_id: item.id

      expect(positioner.call(device, direction: :last).success).to have_attributes(label: /Test/)
    end

    context "with manual playlist" do
      before { playlist_repository.update device.playlist_id, mode: "manual" }

      it "answers current screen and does not advance position" do
        screen = positioner.call(device).value!
        expect(positioner.call(device).value!).to have_attributes(id: screen.id)
      end

      it "answers next screen when command is given" do
        positioner.call device

        screen = Factory[:screen, label: "Test"]

        Factory[
          :playlist_item,
          playlist_id: device.playlist_id,
          screen_id: screen.id,
          position: 2
        ]

        expect(positioner.call(device, command: "button").success).to have_attributes(id: screen.id)
      end
    end

    it "logs debug message for movement" do
      positioner.call device
      expect(logger.reread).to match(/DEBUG.+Updated playlist.+\d+.+to.+forward/)
    end

    it "answers failure with invalid direction" do
      expect(positioner.call(device, direction: :bogus)).to be_failure(
        "Invalid playlist direction: bogus."
      )
    end

    it "answers failure when playlist can't be found" do
      expect(positioner.call(Factory[:device])).to be_failure(
        "Unable to obtain next screen. Can't find playlist with ID: nil."
      )
    end

    it "answers failure when playlist is empty" do
      playlist = Factory[:playlist]
      device = Factory[:device, playlist_id: playlist.id]

      expect(positioner.call(device)).to be_failure(
        "Unable to obtain next screen. Playlist has no items."
      )
    end

    context "with scheduled items" do
      subject(:positioner) { described_class.new clock: }

      let(:clock) { class_double Time, now: Time.new(2026, 12, 1, 8, 0, 0) }

      def item_for(label) = item_repository.all.find { it.screen.label == label }

      before do
        Factory[
          :playlist_item,
          playlist_id: device.playlist_id,
          screen_id: Factory[:screen, label: "Morning"].id,
          position: 2,
          repeat_type: "day",
          start_at: Time.new(2026, 11, 1, 5, 0, 0),
          stop_at: Time.new(2026, 11, 1, 9, 30, 0)
        ]

        Factory[
          :playlist_item,
          playlist_id: device.playlist_id,
          screen_id: Factory[:screen, label: "Evening"].id,
          position: 3,
          repeat_type: "day",
          start_at: Time.new(2026, 11, 1, 19, 0, 0),
          stop_at: Time.new(2026, 11, 1, 23, 0, 0)
        ]
      end

      it "skips items which are not scheduled" do
        labels = Array.new(3) { positioner.call(device).value!.label }
        expect(labels).to match([/Morning/, /Welcome/, /Morning/])
      end

      it "skips unscheduled items when moving backward" do
        screen = positioner.call(device, command: "button", direction: :backward).value!
        expect(screen).to have_attributes(label: "Morning")
      end

      it "answers last scheduled item" do
        screen = positioner.call(device, command: "button", direction: :last).value!
        expect(screen).to have_attributes(label: "Morning")
      end

      it "skips hidden items" do
        item_repository.update item_for("Morning").id, hidden_at: Time.new(2026, 1, 1)

        expect(positioner.call(device).value!).to have_attributes(label: /Welcome/)
      end

      it "keeps current item when nothing is scheduled" do
        item_repository.all.each { item_repository.update it.id, hidden_at: Time.new(2026, 1, 1) }
        expect(positioner.call(device).value!).to have_attributes(label: /Welcome/)
      end

      it "uses all items when nothing is scheduled and there is no current item" do
        item_repository.all.each { item_repository.update it.id, hidden_at: Time.new(2026, 1, 1) }
        playlist_repository.update device.playlist_id, current_item_id: nil

        expect(positioner.call(device).value!).to have_attributes(label: "Morning")
      end

      it "keeps scheduled current item for manual playlist" do
        playlist_repository.update device.playlist_id, mode: "manual"
        expect(positioner.call(device).value!).to have_attributes(label: /Welcome/)
      end

      it "leaves current item for manual playlist once no longer scheduled" do
        playlist_repository.update device.playlist_id,
                                   mode: "manual",
                                   current_item_id: item_for("Evening").id

        expect(positioner.call(device).value!).to have_attributes(label: /Welcome/)
      end
    end
  end
end
