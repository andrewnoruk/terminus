# frozen_string_literal: true

require "core"

module Terminus
  module Aspects
    module Playlists
      module Items
        # Normalizes validated playlist item attributes for persistence.
        #
        # Schedule times are stored as wall clock times (no zone) and the `hidden` flag, used by
        # forms, is translated into a `hidden_at` timestamp.
        class Normalizer
          KEYS = %i[
            screen_id
            repeat_interval
            repeat_type
            repeat_days
            last_day_of_month
            start_at
            stop_at
            hidden_at
          ].freeze

          TIMES = %i[start_at stop_at hidden_at].freeze

          def initialize keys: KEYS, times: TIMES, clock: Time
            @keys = keys
            @times = times
            @clock = clock
          end

          def call attributes, record: nil
            attributes = attributes.to_h

            attributes.slice(*keys)
                      .merge! schedule_times(attributes),
                              repeat_days(attributes),
                              hidden_time(attributes, record)
          end

          private

          attr_reader :keys, :times, :clock

          def schedule_times(attributes) = attributes.slice(*times).transform_values { wall it }

          def repeat_days attributes
            return Core::EMPTY_HASH unless attributes.key? :repeat_days

            {repeat_days: Array(attributes[:repeat_days])}
          end

          def hidden_time attributes, record
            return Core::EMPTY_HASH unless attributes.key? :hidden
            return {hidden_at: nil} unless attributes[:hidden]

            {hidden_at: (record && record.hidden_at) || wall(clock.now)}
          end

          def wall time
            return unless time

            Time.new time.year, time.month, time.day, time.hour, time.min, time.sec
          end
        end
      end
    end
  end
end
