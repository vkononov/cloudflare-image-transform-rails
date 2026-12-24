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

  def test_the_commented_settings_are_the_defaults
    run_generator
    load initializer
    defaults = settings
    uncomment_settings
    load initializer

    assert_equal defaults, settings
    refute Cloudflare::Image::Transform.configuration.enabled
  end

  def test_the_examples_in_the_initializer_are_accepted_by_the_gem
    run_generator
    File.write(File.join(destination_root, 'examples.rb'), example_assignment)
    load File.join(destination_root, 'examples.rb')

    assert_equal %w[thumbnail card], Cloudflare::Image::Transform.configuration.presets.keys
  end

  private

  def initializer
    File.join(destination_root, INITIALIZER)
  end

  def uncomment_settings
    File.write(initializer, File.read(initializer).gsub(/^  # (config\.)/, '  \1'))
  end

  def example_assignment
    example = File.read(initializer)[/(?:^  #   .*\n)+/].gsub(/^  #   /, '')
    "Cloudflare::Image::Transform.configure do |config|\n  config.presets = #{example}end\n"
  end

  def settings
    configuration = Cloudflare::Image::Transform.configuration
    %i[host absolute image_options presets].to_h do |name|
      [name, configuration.public_send(name)]
    end
  end
end
