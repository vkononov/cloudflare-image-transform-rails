$LOAD_PATH.unshift File.expand_path('../lib', __dir__)

require 'logger'
require 'rails'
require 'action_controller/railtie'
require 'action_view/railtie'

require 'cloudflare/image/transform/rails'

require 'minitest/autorun'
