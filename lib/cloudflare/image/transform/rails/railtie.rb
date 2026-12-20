require 'rails/railtie'

module Cloudflare
  module Image
    module Transform
      module Rails
        class Railtie < ::Rails::Railtie
          # Cloudflare transforms images only on a Cloudflare zone, so local and test
          # environments keep the original paths. An initializer can still set `enabled`.
          initializer 'cloudflare.image.transform.rails.enabled', before: :load_config_initializers do
            local = ::Rails.env.development? || ::Rails.env.test?
            Cloudflare::Image::Transform.configuration.enabled = !local
          end
        end
      end
    end
  end
end
