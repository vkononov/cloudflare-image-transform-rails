require 'test_helper'
require 'rails/generators/test_case'
require 'generators/cloudflare_image_transform/install_generator'

class InstallGeneratorTest < Rails::Generators::TestCase
  tests CloudflareImageTransform::Generators::InstallGenerator
  destination File.join(Dir.tmpdir, 'cloudflare_image_transform_generator')
  setup :prepare_destination
  teardown { Cloudflare::Image::Transform.configuration = nil }

  INITIALIZER = 'config/initializers/cloudflare_image_transform.rb'.freeze

  def test_creates_an_initializer_that_loads_without_changing_the_defaults
    run_generator
    load File.join(destination_root, INITIALIZER)

    assert_equal({}, Cloudflare::Image::Transform.configuration.presets)
  end

  def test_every_example_in_the_initializer_is_accepted_by_the_gem
    run_generator
    path = File.join(destination_root, INITIALIZER)
    File.write(path, File.read(path).gsub(/^  # (config\.)/, '  \1'))
    load path

    configuration = Cloudflare::Image::Transform.configuration

    assert_equal 'www.example.com', configuration.host
    assert_equal %w[card], configuration.presets.keys
    assert_equal({format: 'auto', quality: 80}, configuration.default_options)
  end
end
