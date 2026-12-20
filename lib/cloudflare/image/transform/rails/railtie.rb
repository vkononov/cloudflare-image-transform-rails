require 'rails/railtie'
require_relative 'helpers'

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

          initializer 'cloudflare.image.transform.rails.helpers' do
            ActiveSupport.on_load(:action_view) do
              include Cloudflare::Image::Transform::Rails::Helpers
            end
          end
        end
      end
    end
  end
end
