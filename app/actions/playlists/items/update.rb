# frozen_string_literal: true

require "core"

module Terminus
  module Actions
    module Playlists
      module Items
        # The update action.
        class Update < Action
          include Deps[
            :htmx_layout,
            repository: "repositories.playlist_item",
            screen_repository: "repositories.screen",
            show_view: "views.playlists.items.show"
          ]

          params do
            required(:id).filled :integer
            required(:playlist_id).filled :integer
            required(:playlist_item).hash { required(:screen_id).filled :integer }
          end

          protected

          def handle request, response
            parameters = request.params

            if parameters.valid?
              save request, response
            else
              render_errors request, response
            end
          end

          def render_errors request, response
            parameters = request.params
            item = find parameters

            halt :unprocessable_content unless item

            response.render view,
                            item:,
                            screens: screen_repository.all,
                            screen_selection: item.screen.label,
                            fields: parameters[:playlist_item] || Core::EMPTY_HASH,
                            errors: parameters.errors[:playlist_item] || Core::EMPTY_HASH,
                            layout: htmx_layout.call(request)
          end

          private

          def save request, response
            parameters = request.params
            id = find(parameters).id

            repository.update id, **parameters[:playlist_item]
            response.render show_view, item: repository.find(id), layout: htmx_layout.call(request)
          end

          def find parameters
            repository.find_by playlist_id: parameters[:playlist_id], id: parameters[:id]
          end
        end
      end
    end
  end
end
