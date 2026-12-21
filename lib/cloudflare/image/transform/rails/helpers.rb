module Cloudflare
  module Image
    module Transform
      module Rails
        module Helpers
          OPTIONS = Transform::Options::OPTIONS.keys.freeze

          # Builds an <img> tag. Transformation options such as `fit` and `quality` go to Cloudflare, and the
          # rest become HTML attributes. An asset name such as 'logo.png' is resolved as `image_tag` does.
          # With `widths`, from the call or the preset, the tag also gets a `srcset`, and `sizes` comes from
          # the preset unless the call gives its own. An SVG is rendered without transformations, since a
          # vector has no pixels to resize, but its source is still validated. With `rejected_sources` set to
          # `:original`, a source the gem refuses is rendered as it was given.
          def cloudflare_image_tag(source, widths: nil, preset: nil, **options)
            source = image_path(source) if asset_name?(source)
            return plain_image_tag(source, preset, options) if vector?(source)

            transformed_image_tag(source, widths, preset, options)
          rescue Transform::InvalidSourceError
            raise unless original_on_rejection?(source)

            tag(:img, html_attributes(options).merge(src: source))
          end

          private

          def transformed_image_tag(source, widths, preset, options)
            transformation = options.slice(*OPTIONS)
            attributes = {width: options[:width], height: options[:height]}.compact.merge(options.except(*OPTIONS))
            attributes[:src] = Transform.url(source, preset: preset, **transformation)
            add_srcset(attributes, source, widths, preset, transformation)

            tag(:img, attributes)
          end

          def original_on_rejection?(source)
            Transform.configuration.rejected_sources == :original && source.is_a?(String) && !source.empty?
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

          def plain_image_tag(source, preset, options)
            Transform.preset(preset) if preset
            Transform::Options.normalize(options.slice(*OPTIONS))
            tag(:img, html_attributes(options).merge(src: untransformed_url(source)))
          end

          def untransformed_url(source)
            configuration = Transform.configuration.dup
            configuration.default_options = {}
            Transform::Transformer.new(configuration).url(source)
          end

          def add_srcset(attributes, source, widths, preset, transformation)
            definition = preset ? Transform.preset(preset) : {}
            widths ||= definition[:widths]
            return unless widths

            attributes[:sizes] ||= definition[:sizes]
            attributes[:srcset] = Transform.srcset(source, widths: widths, preset: preset, **transformation)
            warn_about_missing_sizes(source) unless attributes[:sizes]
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
