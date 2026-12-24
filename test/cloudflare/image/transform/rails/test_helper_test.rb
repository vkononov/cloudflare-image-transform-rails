require 'test_helper'

class TestHelperTest < Minitest::Test
  include Cloudflare::Image::Transform::Rails::TestHelper

  def setup
    Cloudflare::Image::Transform.configuration.enabled = false
  end

  def teardown
    Cloudflare::Image::Transform.configuration = nil
  end

  def test_turns_transformations_on_for_the_block_only
    inside = with_transformations { Cloudflare::Image::Transform.url('/a.jpg', width: 10) }

    assert_equal '/cdn-cgi/image/format=auto,width=10/a.jpg', inside
    assert_equal '/a.jpg', Cloudflare::Image::Transform.url('/a.jpg', width: 10)
  end

  def test_restores_the_setting_when_the_block_raises
    assert_raises(RuntimeError) { with_transformations { raise 'boom' } }

    refute Cloudflare::Image::Transform.configuration.enabled
  end

  def test_keeps_transformations_on_when_they_were_already_on
    Cloudflare::Image::Transform.configuration.enabled = true
    inside = with_transformations { Cloudflare::Image::Transform.configuration.enabled }

    assert inside
    assert Cloudflare::Image::Transform.configuration.enabled
  end
end
