require 'test_helper'
require 'action_view/test_case'

class HelpersSrcTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  setup do
    Cloudflare::Image::Transform.configure do |config|
      config.enabled = true
      config.presets = {card: {widths: [320, 480, 720, 1080], sizes: '100vw'}, fixed: {width: 500, widths: [250, 500]}}
    end
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
  end

  def test_src_uses_the_middle_width_when_none_is_given
    {[320, 640] => 640, [320, 480, 640] => 480, [1080, 320, 720, 480] => 720}.each do |widths, expected|
      html = cloudflare_image_tag('/a.jpg', widths: widths, sizes: '100vw', alt: '')

      assert_equal "/cdn-cgi/image/format=auto,width=#{expected}/a.jpg", attribute(html, 'src'),
                   "widths: #{widths.inspect}"
      assert_nil attribute(html, 'width'), "widths: #{widths.inspect}"
    end
    assert_equal '/cdn-cgi/image/format=auto,width=720/a.jpg',
                 attribute(cloudflare_image_tag('/a.jpg', preset: :card), 'src')
  end

  def test_src_keeps_a_width_from_the_call_the_preset_or_the_default_options
    Cloudflare::Image::Transform.configuration.default_options = {width: 900}

    {{preset: :card, width: 300} => 300, {preset: :fixed} => 500, {widths: [320]} => 900}.each do |options, expected|
      html = cloudflare_image_tag('/a.jpg', **options)

      assert_equal "/cdn-cgi/image/format=auto,width=#{expected}/a.jpg", attribute(html, 'src'),
                   "options: #{options.inspect}"
    end
  end

  def test_src_has_no_width_without_widths
    assert_equal '/cdn-cgi/image/fit=cover,format=auto/a.jpg',
                 attribute(cloudflare_image_tag('/a.jpg', fit: :cover), 'src')
  end

  private

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
