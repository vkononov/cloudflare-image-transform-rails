require 'test_helper'
require 'action_view/test_case'

class HelpersSizesTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  SIZES = '(min-width: 768px) 50vw, 100vw'.freeze

  setup do
    Cloudflare::Image::Transform.configure do |config|
      config.enabled = true
      config.presets = {card: {widths: [320, 640], sizes: SIZES}}
    end
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
  end

  def test_lazy_images_let_the_browser_measure_them_and_keep_the_sizes_as_a_fallback
    ['lazy', :lazy].each do |loading|
      html = cloudflare_image_tag('/uploads/photo.jpg', preset: :card, loading: loading, alt: '')

      assert_equal "auto, #{SIZES}", attribute(html, 'sizes')
    end
    html = cloudflare_image_tag('/uploads/photo.jpg', preset: :card, sizes: '50px', loading: 'lazy', alt: '')

    assert_equal 'auto, 50px', attribute(html, 'sizes')
  end

  def test_images_that_load_right_away_keep_their_sizes
    [{}, {loading: 'eager'}, {fetchpriority: 'high'}].each do |attributes|
      html = cloudflare_image_tag('/uploads/photo.jpg', preset: :card, alt: '', **attributes)

      assert_equal SIZES, attribute(html, 'sizes')
    end
  end

  def test_no_sizes_are_written_when_no_srcset_is_built
    Cloudflare::Image::Transform.configuration.enabled = false

    html = cloudflare_image_tag('/uploads/photo.jpg', preset: :card, sizes: '50px', loading: 'lazy', alt: '')

    assert_nil attribute(html, 'srcset')
    assert_nil attribute(html, 'sizes')
  end

  private

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
