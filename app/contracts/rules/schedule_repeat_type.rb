# auto_register: false
# frozen_string_literal: true

module Terminus
  module Contracts
    module Rules
      # Ensures a repeating schedule has a start to repeat from.
      ScheduleRepeatType = lambda do |item, on|
        type = item[:repeat_type]

        on.failure "must have a start to repeat from" if type && type != "none" && !item[:start_at]
      end
    end
  end
end
