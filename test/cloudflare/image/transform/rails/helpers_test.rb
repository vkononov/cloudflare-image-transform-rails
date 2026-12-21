require 'test_helper'
require 'action_view/test_case'

class HelpersTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  setup do
    @log = StringIO.new
    @logger = ::Rails.logger
    ::Rails.logger = Logger.new(@log)
    Cloudflare::Image::Transform.configure do |config|
      config.enabled = true
      config.presets = {card: {width: 640, height: 360, fit: :cover},
                        gallery: {fit: :cover, widths: [320, 640], sizes: '(min-width: 768px) 50vw, 100vw'}}
    end
  end

  teardown do
    ::Rails.logger = @logger
    Cloudflare::Image::Transform.configuration = nil
  end

  def test_sends_transformation_options_to_cloudflare_and_keeps_the_rest_as_html_attributes
    html = cloudflare_image_tag('/uploads/photo.jpg', width: 400, fit: :cover, alt: 'Photo', class: 'hero')

    assert_equal '/cdn-cgi/image/fit=cover,width=400/uploads/photo.jpg', attribute(html, 'src')
    assert_equal '400', attribute(html, 'width')
    assert_equal 'Photo', attribute(html, 'alt')
    assert_equal 'hero', attribute(html, 'class')
    assert_nil attribute(html, 'fit')
  end

  def test_builds_a_srcset_from_widths
    html = cloudflare_image_tag('/uploads/photo.jpg', widths: [320, 640], width: 640, sizes: '100vw', alt: '')

    assert_equal '/cdn-cgi/image/width=640/uploads/photo.jpg', attribute(html, 'src')
    assert_equal '/cdn-cgi/image/width=320/uploads/photo.jpg 320w, /cdn-cgi/image/width=640/uploads/photo.jpg 640w',
                 attribute(html, 'srcset')
    assert_equal '100vw', attribute(html, 'sizes')
    assert_empty @log.string
  end

  def test_warns_when_widths_are_given_without_sizes
    html = cloudflare_image_tag('/uploads/photo.jpg', widths: [320, 640], alt: '')

    assert attribute(html, 'srcset')
    assert_includes @log.string, 'add `sizes`'
  end

  def test_uses_a_preset_for_the_url_and_every_srcset_candidate
    html = cloudflare_image_tag('/uploads/photo.jpg', preset: :card, widths: [320, 640], sizes: '100vw', alt: '')

    assert_equal '/cdn-cgi/image/fit=cover,height=360,width=640/uploads/photo.jpg', attribute(html, 'src')
    assert_includes attribute(html, 'srcset'), '/cdn-cgi/image/fit=cover,height=180,width=320/uploads/photo.jpg 320w'
  end

  def test_takes_widths_and_sizes_from_the_preset
    html = cloudflare_image_tag('/uploads/photo.jpg', preset: :gallery, alt: '')

    assert_equal '/cdn-cgi/image/fit=cover,width=320/uploads/photo.jpg 320w, ' \
                 '/cdn-cgi/image/fit=cover,width=640/uploads/photo.jpg 640w', attribute(html, 'srcset')
    assert_equal '(min-width: 768px) 50vw, 100vw', attribute(html, 'sizes')
    assert_nil attribute(html, 'widths')
    assert_empty @log.string
  end

  def test_widths_and_sizes_in_the_call_replace_the_preset_values
    html = cloudflare_image_tag('/uploads/photo.jpg', preset: :gallery, widths: [100], sizes: '50px', alt: '')

    assert_equal '/cdn-cgi/image/fit=cover,width=100/uploads/photo.jpg 100w', attribute(html, 'srcset')
    assert_equal '50px', attribute(html, 'sizes')
  end

  def test_keeps_the_original_image_when_transformations_are_disabled
    Cloudflare::Image::Transform.configuration.enabled = false

    html = cloudflare_image_tag('/uploads/photo.jpg', widths: [320, 640], width: 640, sizes: '100vw', alt: '')

    assert_equal '/uploads/photo.jpg', attribute(html, 'src')
    assert_nil attribute(html, 'srcset')
  end

  def test_warns_about_missing_sizes_even_when_transformations_are_disabled
    Cloudflare::Image::Transform.configuration.enabled = false

    cloudflare_image_tag('/uploads/photo.jpg', widths: [320, 640], alt: '')

    assert_includes @log.string, 'add `sizes`'
  end

  def test_resolves_an_asset_name_through_the_asset_helpers
    Cloudflare::Image::Transform.configuration.allowed_origins = ['cdn.example.net']
    ActionController::Base.asset_host = 'https://cdn.example.net'

    html = cloudflare_image_tag('logo.png', width: 64, alt: '')

    assert_equal '/cdn-cgi/image/width=64/https://cdn.example.net/images/logo.png', attribute(html, 'src')
  ensure
    ActionController::Base.asset_host = nil
  end

  def test_renders_an_svg_as_it_is
    ['/uploads/logo.svg', '/uploads/LOGO.SVG?v=2', 'https://cdn.example.net/logo.svg'].each do |source|
      html = cloudflare_image_tag(source, preset: :gallery, widths: [48, 96], width: 48, fit: :cover, sizes: '48px',
                                          alt: 'Logo')

      assert_equal source, attribute(html, 'src')
      assert_equal '48', attribute(html, 'width')
      refute_match(/srcset|sizes|fit|widths|preset/, html)
    end
  end

  def test_rejects_an_untrusted_remote_source
    assert_raises(Cloudflare::Image::Transform::OriginNotAllowedError) do
      cloudflare_image_tag('https://evil.example.net/photo.jpg', width: 400, alt: '')
    end
  end

  def test_rejects_an_invalid_transformation_option
    assert_raises(Cloudflare::Image::Transform::InvalidOptionError) do
      cloudflare_image_tag('/uploads/photo.jpg', width: 400, fit: :stretch, alt: '')
    end
  end

  def test_builds_the_tag_without_a_rails_logger
    ::Rails.logger = nil

    assert attribute(cloudflare_image_tag('/uploads/photo.jpg', widths: [320], alt: ''), 'srcset')
  end

  private

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
