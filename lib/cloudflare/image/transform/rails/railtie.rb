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
            # `ActionView::TestCase` does not inherit from the views, so an app's helper tests need it too.
            %i[action_view action_view_test_case].each do |target|
              ActiveSupport.on_load(target) { include Cloudflare::Image::Transform::Rails::Helpers }
            end
          end
        end
      end
    end
  end
end
