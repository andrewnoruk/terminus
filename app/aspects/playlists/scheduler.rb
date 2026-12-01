# frozen_string_literal: true

module Terminus
  module Aspects
    module Playlists
      # Answers whether a playlist item is scheduled to be shown at a specific time.
      class Scheduler
        def initialize schedule: Schedule
          @schedule = schedule
        end

        def call(item, at: Time.now) = schedule.new(item).active?(at)

        private

        attr_reader :schedule
      end
    end
  end
end
