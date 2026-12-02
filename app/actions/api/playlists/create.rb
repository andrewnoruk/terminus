# frozen_string_literal: true

require "core"

module Terminus
  module Actions
    module API
      module Playlists
        # The create action.
        class Create < Base
          include Deps[
            "aspects.playlists.items.normalizer",
            repository: "repositories.playlist",
            item_repository: "repositories.playlist_item"
          ]

          include Initable[serializer: Serializers::Playlist]

          using Refines::Actions::Response

          contract Contracts::API::Playlists::Create

          protected

          def handle request, response
            parameters = request.params

            if parameters.valid?
              playlist = save parameters[:playlist]
              response.body = {data: serializer.new(playlist).to_h}.to_json
            else
              unprocessable_content parameters, response
            end
          end

          private

          def save attributes
            items = Array(attributes[:items]).map { normalizer.call it }
            playlist = repository.create_with_items attributes, items
            repository.with_items.by_pk(playlist.id).one
          end

          def unprocessable_content parameters, response
            response.with_details problem[
              type: "/problem_details#playlist_payload",
              status: :unprocessable_content,
              detail: translate("api.shared.errors.validation"),
              instance: "/api/playlists",
              extensions: {errors: parameters.errors.to_h}
            ]
          end
        end
      end
    end
  end
end
