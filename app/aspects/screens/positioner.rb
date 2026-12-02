# frozen_string_literal: true

require "dry/monads"
require "initable"

module Terminus
  module Aspects
    module Screens
      # Updates a device's playlist current item by position.
      class Positioner
        include Deps[
          :i18n,
          :logger,
          "aspects.playlists.scheduler",
          playlist_repository: "repositories.playlist",
          item_repository: "repositories.playlist_item"
        ]
        include Initable[
          directions: {forward: :subsequent, backward: :previous, first: :first, last: :last},
          clock: Time
        ]
        include Dry::Monads[:result]

        def call device, direction: :forward, command: :skip
          find_playlist(device).bind { |playlist| process command, playlist, by: direction }
                               .bind { |item| obtain_screen item }
        end

        private

        def find_playlist device
          id = device.playlist_id
          playlist = playlist_repository.find id

          return Success playlist if playlist

          Failure "Unable to obtain next screen. Can't find playlist with ID: #{id.inspect}."
        end

        def process command, playlist, by:
          if command != :skip || playlist.automatic?
            update playlist, by:
          else
            hold playlist
          end
        end

        # Manual playlists stay put unless the current item is no longer scheduled.
        def hold playlist
          item = playlist.current_item

          return Success item if !item || scheduler.call(item, at: clock.now)

          update playlist, by: :forward
        end

        def update playlist, by:
          direction = directions[by]

          return Failure "Invalid playlist direction: #{by}." unless direction

          item = find_item playlist, direction

          playlist_repository.update_current_item playlist, item
          logger.debug { "Updated playlist #{playlist.id} current item position to: #{by}." }
          Success item
        end

        def find_item playlist, direction
          items = scheduled_items playlist

          return playlist.current_item if items.empty?

          position = playlist.current_item_position

          case direction
            when :subsequent then items.find { it.position > position } || items.first
            when :previous then items.rfind { it.position < position } || items.last
            else items.public_send direction
          end
        end

        # Answers items scheduled for now. When items exist but none are scheduled, the current
        # item is kept (see above) so a device is never left without a screen.
        def scheduled_items playlist
          now = clock.now
          items = item_repository.where playlist_id: playlist.id
          scheduled = items.select { scheduler.call it, at: now }

          if scheduled.empty? && items.any? && !playlist.current_item
            items
          else
            scheduled
          end
        end

        def obtain_screen item
          return Success item.screen if item

          Failure i18n.translate("aspects.screens.positioner.empty_playlist")
        end
      end
    end
  end
end
