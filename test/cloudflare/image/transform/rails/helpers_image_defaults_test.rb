require 'test_helper'
require 'action_view/test_case'

class HelpersImageDefaultsTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  SIZES = '(min-width: 768px) 50vw, 100vw'.freeze

  setup do
    skip 'Rails before 7.0 has no image_loading or image_decoding settings' unless respond_to?(:image_loading)

    @previous = [ActionView::Helpers::AssetTagHelper.image_loading, ActionView::Helpers::AssetTagHelper.image_decoding]
    ActionView::Helpers::AssetTagHelper.image_loading = 'lazy'
    ActionView::Helpers::AssetTagHelper.image_decoding = 'async'
    Cloudflare::Image::Transform.configure do |config|
      config.enabled = true
      config.presets = {card: {widths: [320, 640], sizes: SIZES}}
    end
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
    next unless @previous

    ActionView::Helpers::AssetTagHelper.image_loading, ActionView::Helpers::AssetTagHelper.image_decoding = @previous
  end

  def test_images_get_the_loading_and_decoding_set_in_rails
    html = cloudflare_image_tag('/uploads/photo.jpg', alt: '')

    assert_equal 'lazy', attribute(html, 'loading')
    assert_equal 'async', attribute(html, 'decoding')
  end

  def test_a_value_given_in_the_call_wins
    html = cloudflare_image_tag('/uploads/photo.jpg', loading: 'eager', decoding: 'sync', alt: '')

    assert_equal 'eager', attribute(html, 'loading')
    assert_equal 'sync', attribute(html, 'decoding')
  end

  def test_images_that_are_not_transformed_get_them_too
    Cloudflare::Image::Transform.configuration.enabled = false
    svg = cloudflare_image_tag('/icons/logo.svg', alt: '')
    photo = cloudflare_image_tag('/uploads/photo.jpg', alt: '')

    [svg, photo].each { |html| assert_equal 'lazy', attribute(html, 'loading') }
  end

  def test_the_default_makes_the_browser_measure_the_image_for_sizes
    html = cloudflare_image_tag('/uploads/photo.jpg', preset: :card, alt: '')

    assert_equal "auto, #{SIZES}", attribute(html, 'sizes')
  end

  private

  def attribute(html, name)
    Nokogiri::HTML.fragment(html).at('img')[name]
  end
end
