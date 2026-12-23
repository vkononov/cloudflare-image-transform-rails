# Cloudflare Image Transform Rails

[![Gem Version](https://img.shields.io/gem/v/cloudflare-image-transform-rails.svg?label=Gem&logo=rubygems&logoColor=white)](https://rubygems.org/gems/cloudflare-image-transform-rails)
[![Ruby](https://img.shields.io/badge/Ruby-2.6%20to%204.0-CC342D?logo=ruby&logoColor=white)](https://github.com/vkononov/cloudflare-image-transform-rails/blob/main/.github/workflows/test.yml)
[![Rails](https://img.shields.io/badge/Rails-5.0%20to%208.1-D30001?logo=rubyonrails&logoColor=white)](https://github.com/vkononov/cloudflare-image-transform-rails/blob/main/Appraisals)
[![Test Matrix](https://img.shields.io/github/actions/workflow/status/vkononov/cloudflare-image-transform-rails/test.yml?branch=main&label=Test%20Matrix&logo=github)](https://github.com/vkononov/cloudflare-image-transform-rails/actions/workflows/test.yml)
[![Lint](https://img.shields.io/github/actions/workflow/status/vkononov/cloudflare-image-transform-rails/lint.yml?branch=main&label=Lint&logo=github)](https://github.com/vkononov/cloudflare-image-transform-rails/actions/workflows/lint.yml)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/license/MIT)

Cloudflare Image Transformations for Ruby on Rails. One view helper builds the `<img>` tag, with validated options and responsive `srcset` support. Built on [cloudflare-image-transform](https://github.com/vkononov/cloudflare-image-transform).

Supports **Rails 5.0 → latest** and **Ruby 2.6 → latest**, with the full Rails/Ruby matrix tested daily in CI.

> [!TIP]
> **Not using Rails?** Use [cloudflare-image-transform](https://github.com/vkononov/cloudflare-image-transform) directly. It works in any Ruby app and shares this gem's configuration, so both can be used in the same app.

## Features

* **One-line integration**: `<%= cloudflare_image_tag '/uploads/photo.jpg', width: 400 %>` in views, with no other wiring.
* **Responsive images**: `widths` builds a `srcset`, and a warning in the Rails log reminds you to add `sizes`.
* **Safe in development**: Transformations are off in development and test, so images keep loading from your own server.
* **Validated and safe by default**: Options are checked, and remote images are refused unless their host is trusted.
* **Lightweight**: No JavaScript, no assets, and no network requests. Cloudflare does the image work.

## Table of Contents

- [Getting Started](#getting-started)
  - [Installation](#installation)
  - [Usage](#usage)
- [Responsive Images](#responsive-images)
- [Configuration](#configuration)
- [Testing](#testing)
- [Development](#development)
  - [Setup](#setup)
  - [Running the Test Suite](#running-the-test-suite)
  - [Code Linting](#code-linting)
- [Contributing](#contributing)
- [License](#license)

## Getting Started

### Installation

* [Enable transformations](https://developers.cloudflare.com/images/optimization/transformations/url/) for the Cloudflare zone that serves your images.

* Add the gem to your Gemfile and bundle:

  ```ruby
  gem 'cloudflare-image-transform-rails'
  ```

* Run the following command to install the gem:

  ```bash
  bundle install
  ```

* Generate the default initializer:

  ```bash
  bin/rails generate cloudflare_image_transform:install
  ```

### Usage

```erb
<%= cloudflare_image_tag '/uploads/photo.jpg', width: 400, fit: :cover, alt: 'Photo' %>
```

With transformations enabled, which is the default outside development and test, this renders:

```html
<img width="400" alt="Photo" src="/cdn-cgi/image/fit=cover,format=auto,width=400/uploads/photo.jpg" />
```

Images are converted to the best format the browser supports, unless you set a `format`.

The source is a root-relative path, an HTTPS URL or an asset name such as `'logo.png'`, which is resolved the way `image_tag` resolves it. Any string without a leading `/` or a scheme is treated as an asset name. When `asset_host` is configured, an asset name resolves to an absolute URL, which must be HTTPS and on a host listed in `allowed_origins`. Otherwise the helper raises `InvalidSourceError` or `OriginNotAllowedError`. Arguments go to one of two places:

| Argument | Goes to |
|----------|---------|
| `width`, `height`, `fit`, `format`, `quality` and the other [Cloudflare options](https://developers.cloudflare.com/images/optimization/features/) | The transformation URL. `width` and `height` are also set on the tag, so the page does not jump while the image loads |
| `size:` | `'400x300'` stands for `width: 400, height: 300`, and `'400'` for a square, as with `image_tag`. Passing it with `width` or `height` raises `ArgumentError` |
| `preset:` | A named set of options, and optionally `widths` and `sizes`. See [Configuration](#configuration) |
| `widths:` | A list of widths for `srcset`. See [Responsive Images](#responsive-images) |
| `absolute:` | `true` makes the URLs absolute, for emails, feeds and anything shown outside your site |
| Anything else, such as `alt`, `class`, `loading` and `sizes` | HTML attributes on the tag |

As with `image_tag`, `loading` and `decoding` default to `config.action_view.image_loading` and `config.action_view.image_decoding` (Rails 7.0 and later), and a value in the call wins. An image that ends up lazy also gets `auto` in front of its `sizes`. See [Responsive Images](#responsive-images).

An SVG source is rendered without transformations, with only `width`, `height` and the HTML attributes, since a vector has no pixels to resize. Its source and options are validated like any other image.

URLs are root-relative by default. With `absolute: true`, or `config.absolute = true` for every image, they start with `https://` and a host. A call can pass `absolute: false` to get a relative URL again. The host is the `host` setting if you have set one. Otherwise it is the one Rails uses for `image_url`, which is `asset_host` when configured, and the host of the current request in a view. That host must be a Cloudflare zone that serves the same paths with `/cdn-cgi/image` enabled, so set `host` when `asset_host` is a separate CDN such as CloudFront or S3. The request host comes from the client, and the port is dropped, so set `host` in production, especially for pages or fragments that are cached or shared. In a mailer there is no request, so set `config.asset_host` in `action_mailer`, or `host` here. Where transformations are on and no host can be found, the helper raises `InvalidOptionError`. Where they are off, the path stays as it is.

```erb
<%= cloudflare_image_tag 'logo.png', absolute: true, alt: 'Logo' %>
```

## Responsive Images

Pass `widths` to get a `srcset`, and always pass `sizes` with it. Without `sizes`, the browser assumes the image fills the screen and picks a larger file than needed. The helper writes a warning to the Rails log if `sizes` is missing, in every environment.

```erb
<%= cloudflare_image_tag '/uploads/photo.jpg', widths: [320, 640, 960, 1280], width: 640,
                         sizes: '(min-width: 960px) 640px, 100vw', alt: 'Photo' %>
```

* **`width`** sizes the `src`, which browsers without `srcset` support use. Without a `width`, here, in the preset, or in `default_options`, the `src` gets the middle one of the `widths` (the larger of the two middle ones when there is an even number).
* **High-density screens**: Include widths for 2x and 3x screens. The `1280` above is for the 640 pixel slot on a 2x screen.
* **Cropped images**: With both `width` and `height`, the height scales with each candidate, so every candidate has the same proportions.

A [preset](#configuration) can hold `widths` and `sizes`, so a slot that appears in several places is described once:

```ruby
config.presets = {
  card: {widths: [320, 480, 720, 1080], sizes: '(min-width: 768px) 50vw, 100vw'}
}
```

```erb
<%= cloudflare_image_tag '/uploads/photo.jpg', preset: :card, alt: 'Photo' %>
```

`widths:` or `sizes:` in the call replace the preset's values, for a slot that is laid out differently:

```erb
<%= cloudflare_image_tag '/uploads/photo.jpg', preset: :card,
                         sizes: '(min-width: 1024px) 33vw, 100vw', alt: 'Photo' %>
```

With `loading: 'lazy'`, the helper writes `sizes="auto, ..."`. Browsers that support `auto` use the width the image has on the page, and the others use your `sizes`. Images that load right away keep your `sizes` as they are. When no `srcset` is built, as in development and test, the tag has no `sizes`.

Write `sizes` in `px`, `vw` and `calc`, not `rem`, which does not follow a font size that your CSS sets on `html`.

See the [base gem](https://github.com/vkononov/cloudflare-image-transform#responsive-images) for more on how `srcset` is built.

## Configuration

Set the settings in `config/initializers/cloudflare_image_transform.rb`, which the installer creates:

```ruby
Cloudflare::Image::Transform.configure do |config|
  config.default_options = {format: :auto, quality: 80}
  config.presets = {card: {width: 640, height: 360, fit: :cover}}
end
```

```erb
<%= cloudflare_image_tag '/uploads/photo.jpg', preset: :card, alt: 'Photo' %>
```

The settings, presets, trusted origins and errors are those of [cloudflare-image-transform](https://github.com/vkononov/cloudflare-image-transform#configuration). This gem changes the default of one setting and adds another:

| Setting | Default | Purpose |
|---------|---------|---------|
| `enabled` | `false` in development and test, `true` elsewhere | The `/cdn-cgi/image` path only exists on Cloudflare, so local environments keep the original image paths. Set `config.enabled = true` in your initializer to override it, for example on a staging server that runs with `RAILS_ENV=development` or `test` behind Cloudflare |
| `rejected_sources` | `:raise` | What the helper does when a source is not in `allowed_origins`, by host or path prefix. `:raise` raises the error. `:original` renders the image as it was given, without transformations, but only for a source that is not in `allowed_origins`. Other source errors, such as an `http://` URL or credentials, still raise, as do unknown presets and invalid transformation options such as an unknown `fit`. Use it when sources come from content you do not control, such as Markdown |

> [!WARNING]
> Remote images are refused unless their host is trusted, and with `rejected_sources = :original` they are shown as they were given. If you pass user-supplied URLs to the helper, read [Trusted Origins](https://github.com/vkononov/cloudflare-image-transform#trusted-origins) first.

## Testing

Transformations are off in the test environment, so the images in your tests keep their original paths. To check the transformed images a page produces, include the helper and wrap the request:

```ruby
ActiveSupport::TestCase.include Cloudflare::Image::Transform::Rails::TestHelper
```

```ruby
test 'articles show transformed images' do
  with_transformations do
    get articles_url

    assert_select "img[src^='/cdn-cgi/image/']"
  end
end
```

`with_transformations` changes a global setting for the length of the block, so use it with Rails' default process-based parallel tests, not with threads.

## Development

### Setup

```bash
bin/setup
```

### Running the Test Suite

```bash
bundle exec appraisal install
bundle exec appraisal rake test
```

> **CI Note:** The GitHub Action [.github/workflows/test.yml](.github/workflows/test.yml) runs these commands across the supported Rails and Ruby matrix daily.

### Code Linting

Run RuboCop, including the Ruby examples in this README:

```bash
bin/lint
```

> **CI Note:** We run `bin/lint --no-fix` via [.github/workflows/lint.yml](.github/workflows/lint.yml) on the latest Ruby only.

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/vkononov/cloudflare-image-transform-rails.

## License

The gem is available as open source under the terms of the [MIT License](LICENSE.txt).
