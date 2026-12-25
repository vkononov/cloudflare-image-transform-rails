source 'https://rubygems.org'

gemspec

# A Ruby library for testing your library against different versions of dependencies
gem 'appraisal'

group :development do
  gem 'rake'

  # Code Linting
  gem 'rubocop', require: false
  gem 'rubocop-md', require: false
  gem 'rubocop-minitest', require: false
  gem 'rubocop-performance', require: false
  gem 'rubocop-rake', require: false
end

group :test do
  gem 'minitest'

  gem 'benchmark' if RUBY_VERSION >= '3.5.0'
  gem 'tsort' if RUBY_VERSION >= '4.1.0'
  gem 'bigdecimal' if RUBY_VERSION >= '3.4.0'
end
