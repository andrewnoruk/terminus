# auto_register: false
# frozen_string_literal: true

module Terminus
  module Schemas
    module Playlists
      # Defines playlist item schema, including the item's schedule.
      Item = Dry::Schema.Params do
        required(:screen_id).filled :integer
        optional(:repeat_type).filled :string,
                                      included_in?: %w[none minute hour day week month year]
        optional(:repeat_interval).filled :integer, gt?: 0
        optional(:repeat_days).maybe(:array) { each :integer, included_in?: [0, 1, 2, 3, 4, 5, 6] }
        optional(:last_day_of_month).filled :bool
        optional(:start_at).maybe :date_time
        optional(:stop_at).maybe :date_time
        optional(:hidden_at).maybe :date_time
        optional(:hidden).filled :bool
      end
    end
  end
end
