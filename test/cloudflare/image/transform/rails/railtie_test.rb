require 'test_helper'
require 'open3'
require 'rbconfig'
require 'tmpdir'

class RailtieTest < Minitest::Test
  BOOT = <<~RUBY.freeze
    require 'logger'
    require 'rails'
    require 'action_view'
    require 'cloudflare/image/transform/rails'

    class TestApp < Rails::Application
      config.root = ARGV.first
      config.eager_load = false
      config.secret_key_base = 'test'
      config.logger = Logger.new(nil)
    end

    # Only the initializers under test run, so old Rails versions do not need to build a full app.
    names = [:load_config_initializers, 'cloudflare.image.transform.rails.enabled',
             'cloudflare.image.transform.rails.helpers']
    Rails.application.initializers.tsort_each do |initializer|
      initializer.run(Rails.application) if names.include?(initializer.name)
    end

    puts Cloudflare::Image::Transform.url('/photo.jpg', width: 400)
    puts ActionView::Base.method_defined?(:cloudflare_image_tag)
  RUBY

  def test_images_keep_their_original_path_in_development_and_test
    assert_equal '/photo.jpg', boot('development').first
    assert_equal '/photo.jpg', boot('test').first
  end

  def test_images_are_transformed_in_other_environments
    assert_equal '/cdn-cgi/image/format=auto,width=400/photo.jpg', boot('production').first
  end

  def test_views_can_use_the_image_tag_helper
    assert_equal 'true', boot('production').last
  end

  def test_an_initializer_can_override_the_default
    override = 'Cloudflare::Image::Transform.configure { |config| config.enabled = true }'

    assert_equal '/cdn-cgi/image/format=auto,width=400/photo.jpg', boot('development', override).first
  end

  private

  # Rails can only load an application once per process, so each environment runs in its own.
  def boot(environment, initializer = nil)
    Dir.mktmpdir do |root|
      if initializer
        FileUtils.mkdir_p(File.join(root, 'config', 'initializers'))
        File.write(File.join(root, 'config', 'initializers', 'image_transform.rb'), initializer)
      end

      lib = File.expand_path('../../../../../lib', __dir__)
      output, errors, status = Open3.capture3({'RAILS_ENV' => environment}, RbConfig.ruby, '-I', lib, '-e', BOOT, root)

      assert_predicate status, :success?, errors
      output.lines.map(&:strip)
    end
  end
end
