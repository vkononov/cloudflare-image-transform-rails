require 'test_helper'
require 'action_view/test_case'

class HelpersAssetHostTest < ActionView::TestCase
  include Cloudflare::Image::Transform::Rails::Helpers

  setup do
    Cloudflare::Image::Transform.configure { |config| config.enabled = true }
  end

  teardown do
    Cloudflare::Image::Transform.configuration = nil
    ActionController::Base.asset_host = nil
  end

  def test_an_asset_keeps_the_url_rails_gives_it_when_transformations_are_off
    Cloudflare::Image::Transform.configuration.enabled = false

    ['http://localhost:3000', 'https://cdn.example.com', '//cdn.example.com', 'cdn.example.com', nil].each do |host|
      ActionController::Base.asset_host = host

      assert_equal image_path('logo.png'), src(cloudflare_image_tag('logo.png', width: 64, absolute: true, alt: ''))
      assert_equal image_path('logo.svg'), src(cloudflare_image_tag('logo.svg', width: 64, alt: ''))
    end
  end

  def test_an_asset_is_still_validated_when_transformations_are_off
    Cloudflare::Image::Transform.configuration.enabled = false
    ActionController::Base.asset_host = 'http://localhost:3000'

    assert_raises(Cloudflare::Image::Transform::InvalidOptionError) { cloudflare_image_tag('logo.png', fit: :bogus) }
    assert_raises(Cloudflare::Image::Transform::InvalidSourceError) { cloudflare_image_tag('../logo.png') }
  end

  def test_an_asset_host_without_a_scheme_is_read_over_https
    ['cdn.example.com', '//cdn.example.com'].each do |host|
      ActionController::Base.asset_host = host

      assert_equal '/cdn-cgi/image/format=auto,width=64/https://cdn.example.com/images/logo.png',
                   src(cloudflare_image_tag('logo.png', width: 64, alt: '')), host
    end
  end

  def test_an_asset_host_without_a_scheme_works_without_a_request
    @request = nil
    ActionController::Base.asset_host = 'cdn.example.com'

    assert_equal 'https://cdn.example.com/cdn-cgi/image/format=auto,width=64/https://cdn.example.com/images/logo.png',
                 src(cloudflare_image_tag('logo.png', width: 64, absolute: true, alt: ''))
  end

  def test_an_http_asset_host_is_rejected_when_transformations_are_on
    ActionController::Base.asset_host = 'http://cdn.example.com'

    assert_raises(Cloudflare::Image::Transform::InvalidSourceError) { cloudflare_image_tag('logo.png', alt: '') }
  end

  private

  def src(html)
    html[/ src="([^"]*)"/, 1]
  end
end
