require 'test_helper'
require 'action_view/test_case'

class HelpersRejectedSourcesTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  REMOVED_ATTRIBUTES = %w[srcset sizes fit widths preset].freeze

  setup do
    Cloudflare::Image::Transform.configure do |config|
      config.enabled = true
      config.rejected_sources = :original
      config.presets = {card: {width: 640, fit: :cover}}
    end
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
  end

  def test_shows_the_original_image_for_a_rejected_source
    ['https://evil.example.net/a.jpg', 'https://evil.example.net/a.svg'].each do |source|
      html = cloudflare_image_tag(source, preset: :card, widths: [320], width: 100, sizes: '50vw', alt: 'Photo')

      assert_equal source, attribute(html, 'src')
      assert_equal %w[100 Photo], [attribute(html, 'width'), attribute(html, 'alt')]
      REMOVED_ATTRIBUTES.each { |name| assert_nil attribute(html, name) }
    end
  end

  def test_shows_the_original_image_when_the_path_prefix_does_not_match
    Cloudflare::Image::Transform.configuration.allowed_origins = ['img.example.net/uploads']

    allowed = cloudflare_image_tag('https://img.example.net/uploads/a.jpg', width: 100, alt: '')
    rejected = cloudflare_image_tag('https://img.example.net/other/a.jpg', width: 100, alt: '')

    assert_includes attribute(allowed, 'src'), '/cdn-cgi/image/'
    assert_equal 'https://img.example.net/other/a.jpg', attribute(rejected, 'src')
  end

  def test_shows_the_normalized_url_for_a_rejected_source
    html = cloudflare_image_tag('https://evil.example.net/my photo.jpg', alt: '')

    assert_equal 'https://evil.example.net/my%20photo.jpg', attribute(html, 'src')
  end

  def test_rejected_sources_still_raise_for_unsafe_sources
    assert_raises(Cloudflare::Image::Transform::InvalidOptionError) do
      cloudflare_image_tag('https://evil.example.net/a.jpg', fit: :bogus, alt: '')
    end
    %w[http://img.test/a.jpg https://u@img.test/a.jpg].each do |source|
      assert_raises(Cloudflare::Image::Transform::InvalidSourceError) { cloudflare_image_tag(source, alt: '') }
    end
  end

  def test_raises_for_a_rejected_source_by_default
    Cloudflare::Image::Transform.configuration.rejected_sources = :raise

    assert_raises(Cloudflare::Image::Transform::OriginNotAllowedError) do
      cloudflare_image_tag('https://evil.example.net/a.jpg', alt: '')
    end
  end

  private

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
