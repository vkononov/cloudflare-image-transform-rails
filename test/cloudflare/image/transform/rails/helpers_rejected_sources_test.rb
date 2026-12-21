require 'test_helper'
require 'action_view/test_case'

class HelpersRejectedSourcesTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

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
      refute_match(/srcset|sizes|fit|widths|preset/, html)
    end
  end

  def test_rejected_sources_still_raise_for_other_mistakes
    assert_raises(Cloudflare::Image::Transform::InvalidOptionError) do
      cloudflare_image_tag('https://evil.example.net/a.jpg', fit: :bogus, alt: '')
    end
    %w[http://img.example.net/a.jpg https://user@img.example.net/a.jpg /a/../b.jpg //cdn.example.net/a.jpg].each do |source|
      assert_raises(Cloudflare::Image::Transform::InvalidSourceError) { cloudflare_image_tag(source, alt: '') }
    end
  end

  private

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
