Cloudflare::Image::Transform.configure do |config|
  # Optional: Return absolute URLs on this host, for emails, feeds, and anything shown outside your site.
  # config.host = 'www.example.com'

  # Optional: Options added to every image.
  # config.default_options = {format: :auto}

  # Optional: Named sets of options, picked with `preset:`.
  # config.presets = {card: {width: 640, height: 360, fit: :cover}}

  # Optional: Remote hosts to build URLs for. Setting a list replaces the default, which trusts only `host`.
  # Root-relative paths are always allowed. Also restrict Sources in Cloudflare, since anyone can type a URL by hand.
  # config.allowed_origins = ['img.example.net/uploads', '*.example.org']

  # Optional: Transformations are off in development and test, and on everywhere else.
  # config.enabled = true
end
