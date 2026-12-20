require 'rails/generators'

module CloudflareImageTransform
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path('templates', __dir__)

      desc 'Creates a Cloudflare Image Transform initializer.'

      def create_initializer
        copy_file 'cloudflare_image_transform.rb', 'config/initializers/cloudflare_image_transform.rb'
      end
    end
  end
end
