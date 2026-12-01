# frozen_string_literal: true

module Terminus
  module Contracts
    module Playlists
      module Items
        # The contract for playlist item updates.
        class Update < Contract
          params do
            required(:id).filled :integer
            required(:playlist_id).filled :integer
            required(:playlist_item).filled Schemas::Playlists::Item
          end

          rule playlist_item: :stop_at do
            Rules::ScheduleStopAt.call values[:playlist_item], key
          end

          rule playlist_item: :repeat_type do
            Rules::ScheduleRepeatType.call values[:playlist_item], key
          end
        end
      end
    end
  end
end
