require 'test_helper'
require 'action_view/test_case'

class HelpersSizeTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  setup do
    Cloudflare::Image::Transform.configure { |config| config.enabled = true }
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
  end

  def test_size_sets_the_width_and_height_like_image_tag
    html = cloudflare_image_tag('/a.jpg', size: '400x300', alt: '')

    assert_equal '400', attribute(html, 'width')
    assert_equal '300', attribute(html, 'height')
    assert_equal '/cdn-cgi/image/format=auto,height=300,width=400/a.jpg', attribute(html, 'src')
    assert_nil attribute(html, 'size')
  end

  def test_a_single_number_makes_a_square
    html = cloudflare_image_tag('/a.jpg', size: 64, alt: '')

    assert_equal %w[64 64], [attribute(html, 'width'), attribute(html, 'height')]
  end

  def test_size_scales_the_height_of_every_srcset_candidate
    html = cloudflare_image_tag('/a.jpg', size: '400x300', widths: [200, 400], sizes: '400px', alt: '')

    assert_equal '/cdn-cgi/image/format=auto,height=150,width=200/a.jpg 200w, ' \
                 '/cdn-cgi/image/format=auto,height=300,width=400/a.jpg 400w', attribute(html, 'srcset')
  end

  def test_size_works_for_images_that_are_not_transformed
    Cloudflare::Image::Transform.configuration.enabled = false
    html = cloudflare_image_tag('/logo.svg', size: '24', alt: '')

    assert_equal %w[24 24], [attribute(html, 'width'), attribute(html, 'height')]
    assert_nil attribute(html, 'size')
  end

  def test_a_size_that_is_not_a_number_is_dropped_like_image_tag_does
    html = cloudflare_image_tag('/a.jpg', size: 'big', alt: '')

    assert_equal '/cdn-cgi/image/format=auto/a.jpg', attribute(html, 'src')
    assert_nil attribute(html, 'width')
    assert_nil attribute(html, 'size')
  end

  def test_a_decimal_size_is_dropped_instead_of_raising
    html = cloudflare_image_tag('/a.jpg', size: '400.5x300', alt: '')

    assert_equal '/cdn-cgi/image/format=auto/a.jpg', attribute(html, 'src')
    assert_nil attribute(html, 'width')
  end

  def test_size_applies_to_a_rejected_source_shown_as_the_original
    Cloudflare::Image::Transform.configuration.rejected_sources = :original
    html = cloudflare_image_tag('https://evil.example.net/a.jpg', size: '400x300', alt: '')

    assert_equal 'https://evil.example.net/a.jpg', attribute(html, 'src')
    assert_equal %w[400 300], [attribute(html, 'width'), attribute(html, 'height')]
    assert_nil attribute(html, 'size')
  end

  def test_size_cannot_be_combined_with_width_or_height
    [{width: 100}, {height: 100}].each do |dimension|
      error = assert_raises(ArgumentError) { cloudflare_image_tag('/a.jpg', size: '400x300', **dimension) }

      assert_equal 'Cannot pass a :size option with a :height or :width option', error.message
    end
  end

  private

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
