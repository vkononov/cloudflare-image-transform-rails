Cloudflare::Image::Transform.configure do |config|
  # Return absolute URLs on this host, for emails, feeds, and anything shown outside your site.
  # config.host = 'www.example.com'

  # Transformations are off in development and test, and on everywhere else.
  # config.enabled = true

  # Options added to every image.
  # config.default_options = {format: :auto}

  # Remote hosts to build URLs for. Setting a list replaces the default, which trusts only `host`.
  # Root-relative paths are always allowed. Also restrict Sources in Cloudflare, since anyone can type a URL by hand.
  # config.allowed_origins = ['img.example.net/uploads', '*.example.org']

  # Render the image as it was given, instead of raising, when a source is not trusted or is invalid.
  # config.rejected_sources = :original

  # Named sets of options, picked with `preset:`. A preset can also hold the `widths` and `sizes` of a responsive image.
  # config.presets = {card: {width: 640, fit: :cover, widths: [320, 640, 960], sizes: '(min-width: 768px) 50vw, 100vw'}}
end
