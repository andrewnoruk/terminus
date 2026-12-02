# auto_register: false
# frozen_string_literal: true

module Terminus
  module Contracts
    module Rules
      # Ensures a schedule stops after it starts.
      ScheduleStopAt = lambda do |item, on|
        start_at, stop_at = item.values_at :start_at, :stop_at

        on.failure "must be after start" if start_at && stop_at && stop_at <= start_at
      end
    end
  end
end
