module Cloudflare
  module Image
    module Transform
      module Rails
        module Helpers
          OPTIONS = Transform::Options::OPTIONS.keys.freeze
          IMAGE_DEFAULTS = {loading: :image_loading, decoding: :image_decoding}.freeze
          SIZE = /\A(\d+)(?:x(\d+))?\z/.freeze
          ORIGIN = %r{\A(?:https?:)?//[^/]+}i.freeze

          # Builds an <img> tag. Transformation options such as `fit` and `quality` go to Cloudflare, and the rest
          # become HTML attributes. An asset name such as 'logo.png' is resolved as `image_tag` does. With `widths`,
          # from the call or the preset, the tag also gets a `srcset`, and `sizes` comes from the preset unless the
          # call gives its own. An SVG is rendered without
          # transformations, since a vector has no pixels to resize. Its source must be a valid HTTPS URL or path,
          # but its host is not checked against Cloudflare Sources. As with `image_tag`, `size: '400x300'` stands for
          # `width` and `height`, and `size: '400'` for a square. It also applies the `loading` and `decoding`
          # defaults from `config.action_view.image_loading` and `image_decoding`. With `absolute: true`, or
          # `config.absolute`, the URLs include a host, which is `host` from the configuration or else the one
          # `image_url` would use.
          def cloudflare_image_tag(source, widths: nil, preset: nil, absolute: nil, **options)
            options = with_image_defaults(expand_size(options))
            origin, source = resolve_asset(source) if asset_name?(source)
            attributes = image_attributes(source, widths, preset, options, absolute_placement(absolute))
            tag(:img, attributes.merge(src: "#{origin}#{attributes[:src]}"))
          end

          private

          def expand_size(options)
            return options unless options[:size]

            if options[:width] || options[:height]
              raise ArgumentError, 'Cannot pass a :size option with a :height or :width option'
            end

            match = SIZE.match(options[:size].to_s)
            options = options.except(:size)
            match ? options.merge(width: match[1], height: match[2] || match[1]) : options
          end

          # Returns the origin to put in front of the finished `src`, and the source to build it from. Cloudflare only
          # takes HTTPS sources. Where transformations are off, the asset keeps the origin Rails gives it, such as
          # 'http://localhost:3000', and only the path is checked.
          def resolve_asset(name)
            if Transform.configuration.enabled
              return [nil, image_path(name, protocol: 'https').sub(%r{\A//}, 'https://')]
            end

            url = image_path(name)
            origin = url[ORIGIN].to_s
            [origin, url.delete_prefix(origin)]
          end

          def image_attributes(source, widths, preset, options, place)
            return plain_attributes(source, preset, options, place) if vector?(source)

            transformed_attributes(source, widths, preset, options, place)
          end

          def absolute_placement(absolute)
            unless [true, false, nil].include?(absolute)
              raise Transform::InvalidOptionError, 'absolute must be true or false'
            end

            return {absolute: false} if absolute == false
            return {} unless absolute || Transform.configuration.absolute
            return {absolute: true} if Transform.configuration.host || !Transform.configuration.enabled

            {host: asset_url_host}
          end

          def asset_url_host
            URI.parse(image_path('/', protocol: 'https')).host || URI.parse(image_url('/')).host ||
              raise(Transform::InvalidOptionError,
                    'absolute needs a host. Set host in the configuration or asset_host in Rails')
          end

          def with_image_defaults(options)
            IMAGE_DEFAULTS.each_with_object(options.dup) do |(attribute, setting), result|
              value = public_send(setting) if respond_to?(setting)
              result[attribute] ||= value if value
            end
          end

          def transformed_attributes(source, widths, preset, options, place)
            transformation = options.slice(*OPTIONS).merge(place)
            attributes = {width: options[:width], height: options[:height]}.compact.merge(options.except(*OPTIONS))
            attributes[:src] = Transform.url(source, preset: preset, **source_options(transformation, preset, widths))
            add_srcset(attributes, source, widths, preset, transformation)

            attributes
          end

          # The `src` is for browsers that ignore `srcset`. Without a width of its own, it gets the middle one.
          def source_options(transformation, preset, widths)
            definition = preset ? Transform.preset(preset) : {}
            widths ||= definition[:widths]
            return transformation unless widths

            inherited = Transform.configuration.image_options.merge(definition)
            return transformation if transformation.fetch(:width) { inherited[:width] }

            sorted = Transform::Options.widths(widths)
            transformation.merge(width: sorted[sorted.size / 2])
          end

          def html_attributes(options)
            options.except(*(OPTIONS - %i[width height]), :sizes)
          end

          def asset_name?(source)
            source.is_a?(String) && !source.start_with?('/') && !source.match?(%r{\A[a-z][a-z0-9+.-]*://}i)
          end

          def vector?(source)
            source.is_a?(String) && source.split(/[?#]/, 2).first.to_s.match?(/\.svg\z/i)
          end

          def plain_attributes(source, preset, options, place)
            Transform.preset(preset) if preset
            Transform::Options.normalize(options.slice(*OPTIONS))
            html_attributes(options).merge(src: untransformed_url(source, place))
          end

          def untransformed_url(source, place)
            configuration = Transform.configuration.dup
            configuration.image_options = {}
            Transform::Transformer.new(configuration).url(source, **place)
          end

          def add_srcset(attributes, source, widths, preset, transformation)
            definition = preset ? Transform.preset(preset) : {}
            widths ||= definition[:widths]
            return unless widths

            sizes = attributes.delete(:sizes) || definition[:sizes]
            warn_about_missing_sizes(source) unless sizes
            srcset = Transform.srcset(source, widths: widths, preset: preset, **transformation)
            attributes.update(srcset: srcset, sizes: sizes) if srcset
          end

          def warn_about_missing_sizes(source)
            ::Rails.logger&.warn("cloudflare_image_tag: add `sizes` when you pass `widths` (#{source}). Without it " \
                                 'the browser assumes the image fills the screen and may load a larger file.')
          end
        end
      end
    end
  end
end
