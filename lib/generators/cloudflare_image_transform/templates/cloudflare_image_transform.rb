Cloudflare::Image::Transform.configure do |config|
  # Makes image URLs absolute on this host, for emails, feeds and anything shown outside your site.
  # By default, URLs are root-relative, such as /cdn-cgi/image/width=400/photo.jpg.
  # config.host = 'www.example.com'

  # Turn transformations on or off.
  # By default, they are off in development and test, and on everywhere else.
  # config.enabled = true

  # Options added to every image. A preset or a call can override them.
  # config.default_options = {format: :auto}

  # Remote hosts whose images can be transformed.
  # Not needed for root-relative paths, which are always allowed.
  # By default, only `host` is trusted, and setting a list replaces that default.
  # Also restrict Sources in Cloudflare, since anyone can type a URL by hand.
  # config.allowed_origins = ['img.example.net/uploads', '*.example.org']

  # What to do with a source that is not in `allowed_origins`.
  # `:raise` (default) raises an error. `:original` renders the image as given, without transformations.
  # config.rejected_sources = :original

  # Named sets of options, used with `preset:`.
  # A preset can also hold the `widths` and `sizes` of a responsive image.
  # config.presets = {card: {width: 640, fit: :cover, widths: [320, 640, 960], sizes: '(min-width: 768px) 50vw, 100vw'}}
end
