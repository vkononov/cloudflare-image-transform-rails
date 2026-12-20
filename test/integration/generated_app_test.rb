require 'test_helper'
require 'bundler'
require 'open3'
require 'tmpdir'

# Builds a real Rails app that uses this gem, then renders a page in it. Only the newest Rails
# runs this, because generating an app from older Rails fails on modern Ruby versions.
class GeneratedAppTest < Minitest::Test
  GEM_ROOT = File.expand_path('../..', __dir__)
  PAGE = "<%= cloudflare_image_tag '/uploads/photo.jpg', widths: [320, 640], width: 640, " \
         "sizes: '100vw', alt: 'Photo' %>\n".freeze
  CONTROLLER = "class ImagesController < ActionController::Base\n  def show; end\nend\n".freeze
  RENDER = <<~'RUBY'.freeze
    session = ActionDispatch::Integration::Session.new(Rails.application)
    session.https!
    session.host! 'localhost'
    session.get '/'
    puts "STATUS:#{session.response.status}"
    puts "BODY:#{session.response.body}"
  RUBY

  class << self
    # Building an app takes a while, so every test shares one.
    def app
      @app ||= build_app
    end

    def build_app
      app = Dir.mktmpdir('cf_image_transform')
      Minitest.after_run { FileUtils.remove_entry(app) }
      Bundler.with_unbundled_env do
        execute app, *rails_new
        gem = "gem 'cloudflare-image-transform-rails', path: '#{GEM_ROOT}'\n"
        File.write(File.join(app, 'Gemfile'), gem, mode: 'a')
        execute app, 'bundle', 'install', '--quiet'
        execute app, 'bin/rails', 'generate', 'cloudflare_image_transform:install'
      end
      write_page(app)
      app
    end

    def execute(app, *command, env: {})
      output, errors, status = Open3.capture3({'RUBYOPT' => '-r logger'}.merge(env), *command, chdir: app)
      raise "#{command.join(' ')} failed:\n#{output}#{errors}" unless status.success?

      output
    end

    private

    def rails_new
      rails = Gem.bin_path('railties', 'rails')
      # Rails pins `erb ~> 4`, so hold erb below 6 on newer Ruby versions.
      script = "begin; gem 'erb', '< 6'; rescue Gem::LoadError; end; load #{rails.dump}"
      ['ruby', '-e', script, '--', 'new', '.', '--quiet', '--skip-bundle', '--skip-git', '--skip-docker',
       '--skip-keeps', '--skip-action-mailer', '--skip-action-mailbox', '--skip-action-text', '--skip-active-record',
       '--skip-active-job', '--skip-active-storage', '--skip-action-cable', '--skip-jbuilder', '--skip-bootsnap',
       '--skip-dev-gems', '--skip-thruster', '--skip-rubocop', '--skip-brakeman', '--skip-ci', '--skip-kamal',
       '--skip-solid', '--skip-devcontainer', '--skip-api', '--skip-asset-pipeline', '--skip-javascript']
    end

    def write_page(app)
      {
        'config/routes.rb' => "Rails.application.routes.draw { root 'images#show' }\n",
        'app/controllers/images_controller.rb' => CONTROLLER,
        'app/views/images/show.html.erb' => PAGE,
        'render.rb' => RENDER
      }.each do |path, content|
        FileUtils.mkdir_p(File.dirname(File.join(app, path)))
        File.write(File.join(app, path), content)
      end
    end
  end

  def setup
    skip unless RUBY_VERSION >= '3.2.0' && Rails::VERSION::STRING.start_with?('8.')
  end

  def test_installer_creates_the_initializer
    assert_path_exists File.join(self.class.app, 'config/initializers/cloudflare_image_transform.rb')
  end

  def test_pages_keep_original_images_in_development
    status, html = render('development')

    assert_equal '200', status
    assert_equal '/uploads/photo.jpg', attribute(html, 'src')
    assert_nil attribute(html, 'srcset')
  end

  def test_pages_use_transformed_images_in_production
    status, html = render('production')

    assert_equal '200', status
    assert_equal '/cdn-cgi/image/width=640/uploads/photo.jpg', attribute(html, 'src')
    assert_equal '/cdn-cgi/image/width=320/uploads/photo.jpg 320w, /cdn-cgi/image/width=640/uploads/photo.jpg 640w',
                 attribute(html, 'srcset')
  end

  private

  def render(environment)
    env = {'RAILS_ENV' => environment, 'SECRET_KEY_BASE_DUMMY' => '1'}
    app = self.class.app
    output = Bundler.with_unbundled_env { self.class.execute(app, 'bin/rails', 'runner', 'render.rb', env: env) }

    [output[/^STATUS:(\d+)/, 1], output[/^BODY:(.*)/m, 1]]
  end

  def attribute(html, name)
    html[/ #{name}="([^"]*)"/, 1]
  end
end
