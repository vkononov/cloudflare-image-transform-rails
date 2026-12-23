Cloudflare::Image::Transform.configure do |config|
  # Turn transformations on or off. Local environments keep the original image paths.
  # config.enabled = !(Rails.env.development? || Rails.env.test?)

  # Your site's host, such as 'www.example.com'. Used for absolute URLs, such as in emails and feeds.
  # config.host = nil

  # Make every image URL absolute, not only those with `absolute: true`.
  # config.absolute = false

  # Options added to every image. Without a `quality`, Cloudflare uses 85.
  # See https://developers.cloudflare.com/images/optimization/features/ for all options.
  # config.image_options = {format: :auto}

  # Named sets of options for `preset:`. `width` sizes the `src`, and `widths` the `srcset`. For example:
  #   {
  #     thumbnail: {width: 160, height: 160, fit: :cover},
  #     card: {width: 640, fit: :cover, widths: [320, 640, 960], sizes: '(min-width: 768px) 50vw, 100vw'}
  #   }
  # config.presets = {}
end
