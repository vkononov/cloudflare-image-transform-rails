require 'test_helper'
require 'action_view/test_case'

class HelpersSvgTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  setup do
    Cloudflare::Image::Transform.configure do |config|
      config.enabled = true
      config.presets = {gallery: {fit: :cover, widths: [320, 640], sizes: '100vw'}}
    end
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
  end

  def test_renders_an_svg_as_it_is
    Cloudflare::Image::Transform.configuration.allowed_origins = ['cdn.example.net']
    ['/uploads/logo.svg', '/uploads/LOGO.SVG?v=2', 'https://cdn.example.net/logo.svg'].each do |source|
      html = cloudflare_image_tag(source, preset: :gallery, widths: [48, 96], width: 48, fit: :cover, sizes: '48px',
                                          alt: 'Logo')

      assert_equal source, attribute(html, 'src')
      assert_equal '48', attribute(html, 'width')
      refute_match(/srcset|sizes|fit|widths|preset/, html)
    end
  end

  def test_validates_an_svg_source_like_any_other
    ['https://evil.example.net/x.svg', 'http://cdn.example.net/x.svg', '//cdn.example.net/x.svg'].each do |source|
      assert_raises(Cloudflare::Image::Transform::Error) { cloudflare_image_tag(source, alt: '') }
    end
  end

  def test_rejects_invalid_options_for_an_svg
    assert_raises(Cloudflare::Image::Transform::InvalidOptionError) do
      cloudflare_image_tag('/uploads/logo.svg', fit: :bogus, alt: '')
    end
    assert_raises(Cloudflare::Image::Transform::InvalidOptionError) do
      cloudflare_image_tag('/uploads/logo.svg', preset: :missing, alt: '')
    end
  end

  def test_serves_an_svg_from_the_configured_host_without_transformations
    Cloudflare::Image::Transform.configuration.host = 'images.example.net'
    Cloudflare::Image::Transform.configuration.default_options = {quality: 80}

    assert_equal 'https://images.example.net/uploads/logo.svg',
                 attribute(cloudflare_image_tag('/uploads/logo.svg', alt: ''), 'src')
  end

  private

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
