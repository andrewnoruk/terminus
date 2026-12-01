# auto_register: false
# frozen_string_literal: true

require "date"

module Terminus
  module Aspects
    module Playlists
      # Models a playlist item's schedule as a recurring calendar event.
      #
      # * Hidden: Never active when `hidden_at` is set.
      # * Unscheduled: Always active when `start_at` isn't set (bounded by `stop_at` when set).
      # * Once: Active from `start_at` until `stop_at` when `repeat_type` is `none`.
      # * Repeating: The `start_at` to `stop_at` window is the first occurrence which repeats every
      #   `repeat_interval` minutes, hours, days, weeks, months, or years. Weeks can be limited to
      #   `repeat_days` (0 = Sunday) and months can use `last_day_of_month`. A repeating item with
      #   no `stop_at` has no window so is always active once started.
      #
      # All times are wall clock times in the server's time zone, same as device sleep.
      class Schedule
        DAY = 86_400
        PERIODS = {"minute" => 60, "hour" => 3_600}.freeze
        LOOKBACK = 366

        # Strips the zone so only wall clock time is compared (immune to daylight saving shifts).
        def self.wall time
          Time.utc time.year, time.month, time.day, time.hour, time.min, time.sec if time
        end

        def initialize item, periods: PERIODS, lookback: LOOKBACK
          @item = item
          @periods = periods
          @lookback = lookback
          @start = self.class.wall item.start_at
          @stop = self.class.wall item.stop_at
          @interval = [item.repeat_interval.to_i, 1].max
        end

        def active? at = Time.now
          now = self.class.wall at

          return false if item.hidden_at
          return open? now unless start
          return false if now < start

          type == "none" ? open?(now) : repeats?(now)
        end

        private

        attr_reader :item, :periods, :lookback, :start, :stop, :interval

        def type = item.repeat_type

        def duration = stop - start

        def open?(now) = !stop || now < stop

        def repeats? now
          return true unless stop
          return false unless duration.positive?

          periods.key?(type) ? periodic?(now) : calendar?(now)
        end

        def periodic?(now) = (now - start).modulo(periods.fetch(type) * interval) < duration

        def calendar?(now) = dates_before(now).any? { |date| occurs?(date) && within?(now, date) }

        # Candidate occurrence dates, newest first, which could still cover the current time.
        def dates_before now
          today = now.to_date
          span = [(duration / DAY).ceil, lookback].min

          (0..span).map { |offset| today - offset }
        end

        def within? now, date
          opening = Time.utc date.year, date.month, date.day, start.hour, start.min, start.sec
          now >= opening && now < opening + duration
        end

        def occurs? date
          return false if date < origin

          case type
            when "day" then every? (date - origin).to_i
            when "week" then weekly? date
            when "month" then monthly? date
            when "year" then yearly? date
            else false
          end
        end

        def weekly? date
          days = Array(item.repeat_days).then { it.empty? ? [origin.wday] : it }

          every?((week_of(date) - week_of(origin)).to_i / 7) && days.include?(date.wday)
        end

        def week_of(date) = date - date.wday

        def monthly? date
          every?(month_of(date) - month_of(origin)) && month_day?(date)
        end

        def month_of(date) = (date.year * 12) + date.month

        def month_day? date
          item.last_day_of_month ? date.next_day.day == 1 : date.day == origin.day
        end

        def yearly? date
          every?(date.year - origin.year) && date.month == origin.month && date.day == origin.day
        end

        def every?(count) = (count % interval).zero?

        def origin = start.to_date
      end
    end
  end
end
