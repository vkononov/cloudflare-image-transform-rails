require 'test_helper'

class ConfigurationTest < Minitest::Test
  def test_rejected_sources_raise_by_default_and_accept_only_known_values
    configuration = Cloudflare::Image::Transform::Configuration.new

    assert_equal :raise, configuration.rejected_sources
    configuration.rejected_sources = :original

    assert_equal :original, configuration.rejected_sources
    assert_raises(Cloudflare::Image::Transform::ConfigurationError) { configuration.rejected_sources = :orginal }
  end
end
