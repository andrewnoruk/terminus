# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Aspects::Playlists::Schedule do
  subject(:scheduler) { Terminus::Aspects::Playlists::Scheduler.new }

  let(:item_class) { Struct.new(*defaults.keys) }

  let :defaults do
    {
      repeat_interval: 1,
      repeat_type: "none",
      repeat_days: [],
      last_day_of_month: false,
      start_at: nil,
      stop_at: nil,
      hidden_at: nil
    }
  end

  def item(**) = item_class.new(**defaults, **)

  def at(text) = Time.strptime(text, "%Y-%m-%d %H:%M")

  describe "#active?" do
    it "answers true when unscheduled" do
      expect(scheduler.call(item)).to be(true)
    end

    it "answers false when hidden" do
      record = item hidden_at: at("2026-01-01 00:00")
      expect(scheduler.call(record, at: at("2026-12-01 08:00"))).to be(false)
    end

    it "answers true before stop without start" do
      record = item stop_at: at("2026-12-25 00:00")
      expect(scheduler.call(record, at: at("2026-12-24 23:59"))).to be(true)
    end

    it "answers false at stop without start" do
      record = item stop_at: at("2026-12-25 00:00")
      expect(scheduler.call(record, at: at("2026-12-25 00:00"))).to be(false)
    end

    it "answers false before start" do
      record = item start_at: at("2026-12-01 05:00")
      expect(scheduler.call(record, at: at("2026-12-01 04:59"))).to be(false)
    end

    it "answers true at start with no stop" do
      record = item start_at: at("2026-12-01 05:00")
      expect(scheduler.call(record, at: at("2026-12-01 05:00"))).to be(true)
    end

    context "with single window" do
      let(:record) { item start_at: at("2026-12-01 05:00"), stop_at: at("2026-12-01 09:30") }

      it "answers true inside window" do
        expect(scheduler.call(record, at: at("2026-12-01 09:29"))).to be(true)
      end

      it "answers false after window" do
        expect(scheduler.call(record, at: at("2026-12-01 09:30"))).to be(false)
      end

      it "answers false same time next day" do
        expect(scheduler.call(record, at: at("2026-12-02 06:00"))).to be(false)
      end
    end

    it "answers true once started when repeating without stop" do
      record = item repeat_type: "day", start_at: at("2026-12-01 05:00")
      expect(scheduler.call(record, at: at("2026-12-09 23:00"))).to be(true)
    end

    it "answers false when repeating window stops before it starts" do
      record = item repeat_type: "day",
                    start_at: at("2026-12-01 05:00"),
                    stop_at: at("2026-12-01 04:00")

      expect(scheduler.call(record, at: at("2026-12-01 05:30"))).to be(false)
    end

    context "with minutes" do
      let :record do
        item repeat_type: "minute",
             repeat_interval: 30,
             start_at: at("2026-12-01 05:00"),
             stop_at: at("2026-12-01 05:10")
      end

      it "answers true inside repeated window" do
        expect(scheduler.call(record, at: at("2026-12-03 17:35"))).to be(true)
      end

      it "answers false outside repeated window" do
        expect(scheduler.call(record, at: at("2026-12-03 17:40"))).to be(false)
      end
    end

    context "with hours" do
      let :record do
        item repeat_type: "hour",
             repeat_interval: 2,
             start_at: at("2026-12-01 06:00"),
             stop_at: at("2026-12-01 06:15")
      end

      it "answers true inside repeated window" do
        expect(scheduler.call(record, at: at("2026-12-02 08:10"))).to be(true)
      end

      it "answers false on skipped hour" do
        expect(scheduler.call(record, at: at("2026-12-02 09:10"))).to be(false)
      end
    end

    context "with days" do
      let :record do
        item repeat_type: "day", start_at: at("2026-12-01 05:00"), stop_at: at("2026-12-01 09:30")
      end

      it "answers true inside window on later day" do
        expect(scheduler.call(record, at: at("2027-03-20 05:00"))).to be(true)
      end

      it "answers false outside window on later day" do
        expect(scheduler.call(record, at: at("2027-03-20 09:30"))).to be(false)
      end

      it "answers false on skipped day with interval" do
        record.repeat_interval = 2
        expect(scheduler.call(record, at: at("2026-12-02 06:00"))).to be(false)
      end

      it "answers true on matching day with interval" do
        record.repeat_interval = 2
        expect(scheduler.call(record, at: at("2026-12-03 06:00"))).to be(true)
      end
    end

    context "with days spanning midnight" do
      let :record do
        item repeat_type: "day", start_at: at("2026-12-01 19:00"), stop_at: at("2026-12-02 05:00")
      end

      it "answers true before midnight" do
        expect(scheduler.call(record, at: at("2026-12-05 23:30"))).to be(true)
      end

      it "answers true after midnight" do
        expect(scheduler.call(record, at: at("2026-12-06 04:59"))).to be(true)
      end

      it "answers false after window" do
        expect(scheduler.call(record, at: at("2026-12-06 05:00"))).to be(false)
      end

      it "answers false after midnight on first day" do
        expect(scheduler.call(record, at: at("2026-12-01 04:00"))).to be(false)
      end
    end

    context "with weeks" do
      # 2026-12-01 is a Tuesday.
      let :record do
        item repeat_type: "week",
             repeat_days: [1, 2, 3, 4, 5],
             start_at: at("2026-12-01 08:00"),
             stop_at: at("2026-12-01 12:30")
      end

      it "answers true on selected day" do
        expect(scheduler.call(record, at: at("2026-12-07 08:30"))).to be(true)
      end

      it "answers false on unselected day" do
        expect(scheduler.call(record, at: at("2026-12-05 08:30"))).to be(false)
      end

      it "answers false on selected day outside window" do
        expect(scheduler.call(record, at: at("2026-12-07 13:00"))).to be(false)
      end

      it "uses start day when no days are selected" do
        record.repeat_days = []

        expect(
          [
            scheduler.call(record, at: at("2026-12-08 09:00")),
            scheduler.call(record, at: at("2026-12-09 09:00"))
          ]
        ).to eq([true, false])
      end

      it "answers false on start day when it isn't selected" do
        record.repeat_days = [3]
        expect(scheduler.call(record, at: at("2026-12-01 09:00"))).to be(false)
      end

      it "answers false on skipped week with interval" do
        record.repeat_interval = 2
        expect(scheduler.call(record, at: at("2026-12-08 09:00"))).to be(false)
      end

      it "answers true on matching week with interval" do
        record.repeat_interval = 2
        expect(scheduler.call(record, at: at("2026-12-15 09:00"))).to be(true)
      end
    end

    context "with months" do
      let :record do
        item repeat_type: "month", start_at: at("2026-01-15 00:00"), stop_at: at("2026-01-16 00:00")
      end

      it "answers true on same day of later month" do
        expect(scheduler.call(record, at: at("2026-12-15 13:00"))).to be(true)
      end

      it "answers false on different day" do
        expect(scheduler.call(record, at: at("2026-12-16 13:00"))).to be(false)
      end

      it "answers true on last day of month" do
        record.last_day_of_month = true
        expect(scheduler.call(record, at: at("2027-02-28 13:00"))).to be(true)
      end

      it "answers false on start day when last day of month" do
        record.last_day_of_month = true
        expect(scheduler.call(record, at: at("2027-02-15 13:00"))).to be(false)
      end
    end

    context "with years" do
      let :record do
        item repeat_type: "year", start_at: at("2020-12-25 00:00"), stop_at: at("2020-12-26 00:00")
      end

      it "answers true on anniversary" do
        expect(scheduler.call(record, at: at("2026-12-25 18:00"))).to be(true)
      end

      it "answers false on other days" do
        expect(scheduler.call(record, at: at("2026-12-26 00:00"))).to be(false)
      end
    end

    it "answers false with unknown repeat type" do
      record = item repeat_type: "bogus",
                    start_at: at("2026-12-01 08:00"),
                    stop_at: at("2026-12-01 12:30")

      expect(scheduler.call(record, at: at("2026-12-01 09:00"))).to be(false)
    end

    it "ignores time zones by comparing wall clock time" do
      record = item repeat_type: "day",
                    start_at: Time.new(2026, 12, 1, 5, 0, 0, "+00:00"),
                    stop_at: Time.new(2026, 12, 1, 9, 30, 0, "+00:00")

      expect(scheduler.call(record, at: Time.new(2026, 12, 2, 6, 0, 0, "-06:00"))).to be(true)
    end
  end
end
