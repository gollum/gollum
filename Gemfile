source 'https://rubygems.org'

gem 'warbler' if RUBY_PLATFORM == 'java'

group :test do
  gem 'selenium-webdriver', require: false
  gem 'capybara', require: false
end

group :development do
  # TODO: force_ruby_platform here is a temporary workaround.
  #   See: https://github.com/protocolbuffers/protobuf/issues/16853
  gem 'google-protobuf', force_ruby_platform: RUBY_PLATFORM.include?('linux-musl')

  gem 'sassc-embedded', '~> 1.80' unless RUBY_PLATFORM.include?('linux-musl')
end

gemspec

gem 'rake', '~> 13.0'
gem "ostruct", '~> 0.6'
