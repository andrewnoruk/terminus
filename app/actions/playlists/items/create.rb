# frozen_string_literal: true

module Terminus
  module Actions
    module Playlists
      module Items
        # The create action.
        class Create < Action
          include Deps[
            :htmx_layout,
            "aspects.playlists.items.normalizer",
            repository: "repositories.playlist_item",
            playlist_repository: "repositories.playlist",
            show_view: "views.playlists.items.show"
          ]

          contract Contracts::Playlists::Items::Create

          protected

          def handle request, response
            parameters = request.params
            playlist = playlist_repository.find parameters[:playlist_id]

            halt :unprocessable_content unless parameters.valid? && playlist

            response.render show_view,
                            item: create(playlist, parameters),
                            layout: htmx_layout.call(request)
          end

          private

          def create playlist, parameters
            item = repository.create_with_position playlist_id: playlist.id,
                                                   **normalizer.call(parameters[:playlist_item])

            playlist_repository.update_current_item playlist, item
            item
          end
        end
      end
    end
  end
end
