module Cloudflare
  module Image
    module Transform
      module Rails
        # Looks up image assets and their host through the asset helpers of a view.
        class AssetUrls
          ORIGIN = %r{\A(?:https?:)?//[^/]+}i.freeze

          def initialize(view)
            @view = view
          end

          # Returns the origin to put in front of the finished `src`, and the source to build it from. Cloudflare only
          # takes HTTPS sources. Where transformations are off, the asset keeps the origin Rails gives it, such as
          # 'http://localhost:3000', and only the path is checked.
          def resolve(name)
            if Transform.configuration.enabled
              return [nil, @view.image_path(name, protocol: 'https').sub(%r{\A//}, 'https://')]
            end

            url = @view.image_path(name)
            origin = url[ORIGIN].to_s
            [origin, url.delete_prefix(origin)]
          end

          def host
            URI.parse(@view.image_path('/', protocol: 'https')).host || URI.parse(@view.image_url('/')).host ||
              raise(Transform::InvalidOptionError,
                    'absolute needs a host. Set host in the configuration or asset_host in Rails')
          end
        end
      end
    end
  end
end
