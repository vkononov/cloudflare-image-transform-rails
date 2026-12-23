require_relative 'lib/cloudflare/image/transform/rails/version'

Gem::Specification.new do |spec|
  spec.name = 'cloudflare-image-transform-rails'
  spec.version = Cloudflare::Image::Transform::Rails::VERSION
  spec.authors = ['Vadim Kononov']
  spec.email = ['vadim@konoson.com']

  spec.summary = 'Cloudflare Image Transformations for Rails with a view helper and responsive srcset'
  spec.description = 'Cloudflare Image Transformations for Ruby on Rails. An image tag helper that serves resized, ' \
                     'responsive images in the best format, with sensible defaults for development and test.'
  spec.homepage = 'https://github.com/vkononov/cloudflare-image-transform-rails'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 2.6.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/releases"
  spec.metadata['rubygems_mfa_required'] = 'true'

  # Ship only what the gem needs at runtime: the library code plus the license
  # and readme. Using an allowlist keeps tests, tooling, and CI config out of
  # the package even as new development files are added over time.
  root_files = %w[LICENSE.txt README.md]
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).select do |f|
      f.start_with?('lib/') || root_files.include?(f)
    end
  end
  spec.require_paths = ['lib']

  spec.add_dependency 'cloudflare-image-transform', '~> 0.5.0'
  spec.add_dependency 'railties', '>= 5.0'
end
