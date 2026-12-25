require 'test_helper'
require 'action_view/test_case'

class HelpersStringKeysTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  setup do
    Cloudflare::Image::Transform.configure do |config|
      config.enabled = true
      config.presets = {gallery: {widths: [320, 640], sizes: '100vw'}}
    end
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
  end

  def test_string_keys_work_like_symbols
    skip 'Ruby before 2.7 only takes symbols as keywords' if RUBY_VERSION < '2.7'

    options = {'preset' => 'gallery', 'width' => 300, 'fit' => 'contain', 'data-id' => 7, alt: ''}

    assert_equal cloudflare_image_tag('/a.jpg', preset: :gallery, width: 300, fit: :contain, 'data-id': 7, alt: ''),
                 cloudflare_image_tag('/a.jpg', **options)
  end
end
