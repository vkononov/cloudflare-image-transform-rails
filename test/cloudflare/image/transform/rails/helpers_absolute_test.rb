require 'test_helper'
require 'action_view/test_case'

class HelpersAbsoluteTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  setup do
    Cloudflare::Image::Transform.configure do |config|
      config.enabled = true
      config.presets = {gallery: {widths: [320, 640], sizes: '100vw'}}
    end
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
    controller&.config&.asset_host = nil
  end

  def test_urls_are_relative_unless_the_call_asks_otherwise
    Cloudflare::Image::Transform.configuration.host = 'www.example.com'

    assert_equal '/cdn-cgi/image/format=auto,width=64/a.jpg',
                 attribute(cloudflare_image_tag('/a.jpg', width: 64), 'src')
  end

  def test_absolute_uses_the_configured_host
    Cloudflare::Image::Transform.configuration.host = 'www.example.com'
    html = cloudflare_image_tag('/a.jpg', preset: :gallery, absolute: true, alt: '')

    assert_equal 'https://www.example.com/cdn-cgi/image/format=auto,width=640/a.jpg', attribute(html, 'src')
    assert_equal 'https://www.example.com/cdn-cgi/image/format=auto,width=320/a.jpg 320w, ' \
                 'https://www.example.com/cdn-cgi/image/format=auto,width=640/a.jpg 640w', attribute(html, 'srcset')
    refute_match(/absolute/, html)
  end

  def test_absolute_without_a_configured_host_uses_the_host_of_the_request
    skip 'Needs a request in the view test' unless controller && request

    html = cloudflare_image_tag('/a.jpg', width: 64, absolute: true, alt: '')

    assert_equal 'https://test.host/cdn-cgi/image/format=auto,width=64/a.jpg', attribute(html, 'src')
  end

  def test_absolute_uses_the_asset_host_of_rails_when_there_is_one
    skip 'Needs a request in the view test' unless controller && request

    controller.config.asset_host = 'cdn.example.com'
    html = cloudflare_image_tag('/a.jpg', width: 64, absolute: true, alt: '')

    assert_equal 'https://cdn.example.com/cdn-cgi/image/format=auto,width=64/a.jpg', attribute(html, 'src')
  end

  def test_absolute_with_the_asset_host_of_rails_applies_to_every_srcset_url
    skip 'Needs a request in the view test' unless controller && request

    controller.config.asset_host = 'cdn.example.com'
    html = cloudflare_image_tag('/a.jpg', preset: :gallery, absolute: true, alt: '')

    assert_equal 'https://cdn.example.com/cdn-cgi/image/format=auto,width=320/a.jpg 320w, ' \
                 'https://cdn.example.com/cdn-cgi/image/format=auto,width=640/a.jpg 640w', attribute(html, 'srcset')
  end

  def test_the_port_of_the_request_is_not_part_of_the_host
    skip 'Needs a request in the view test' unless controller && request

    request.host = 'www.example.com'
    request.port = 3000
    html = cloudflare_image_tag('/a.jpg', width: 64, absolute: true, alt: '')

    assert_equal 'https://www.example.com/cdn-cgi/image/format=auto,width=64/a.jpg', attribute(html, 'src')
  end

  def test_the_absolute_setting_makes_every_image_absolute_unless_the_call_says_otherwise
    skip 'Needs a request in the view test' unless controller && request

    Cloudflare::Image::Transform.configuration.absolute = true

    assert_equal 'https://test.host/cdn-cgi/image/format=auto,width=64/a.jpg',
                 attribute(cloudflare_image_tag('/a.jpg', width: 64, alt: ''), 'src')
    assert_equal 'https://test.host/uploads/logo.svg',
                 attribute(cloudflare_image_tag('/uploads/logo.svg', alt: ''), 'src')
    assert_equal '/cdn-cgi/image/format=auto,width=64/a.jpg',
                 attribute(cloudflare_image_tag('/a.jpg', width: 64, absolute: false, alt: ''), 'src')
  end

  def test_absolute_applies_to_an_svg
    Cloudflare::Image::Transform.configuration.host = 'www.example.com'

    assert_equal 'https://www.example.com/uploads/logo.svg',
                 attribute(cloudflare_image_tag('/uploads/logo.svg', absolute: true, alt: ''), 'src')
  end

  def test_absolute_must_be_true_or_false
    assert_raises(Cloudflare::Image::Transform::InvalidOptionError) { cloudflare_image_tag('/a.jpg', absolute: 'yes') }
  end

  def test_absolute_without_any_host_raises
    @request = nil

    assert_raises(Cloudflare::Image::Transform::InvalidOptionError) { cloudflare_image_tag('/a.jpg', absolute: true) }
  end

  def test_absolute_keeps_the_original_path_when_transformations_are_off
    @request = nil
    Cloudflare::Image::Transform.configuration.enabled = false

    assert_equal '/a.jpg', attribute(cloudflare_image_tag('/a.jpg', width: 64, absolute: true, alt: ''), 'src')
  end

  private

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
