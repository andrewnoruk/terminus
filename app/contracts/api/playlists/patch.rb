# frozen_string_literal: true

module Terminus
  module Contracts
    module API
      module Playlists
        # The contract for API playlist patches.
        class Patch < Contract
          params do
            required(:id).filled :integer

            required(:playlist).filled(:hash) do
              optional(:current_item_id).filled :integer
              required(:name).filled :string
              required(:label).filled :string
              optional(:mode).filled :string
              optional(:items).maybe(:array) { each :hash, Schemas::Playlists::Item }
            end
          end

          rule(playlist: :items).each do |index:|
            path = [:playlist, :items, index]

            Rules::ScheduleStopAt.call value, key([*path, :stop_at])
            Rules::ScheduleRepeatType.call value, key([*path, :repeat_type])
          end
        end
      end
    end
  end
end
