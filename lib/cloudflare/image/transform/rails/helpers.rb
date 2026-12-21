module Cloudflare
  module Image
    module Transform
      module Rails
        module Helpers
          OPTIONS = Transform::Options::OPTIONS.keys.freeze

          # Builds an <img> tag. Transformation options such as `fit` and `quality` go to Cloudflare,
          # and the rest become HTML attributes. With `widths`, from the call or the preset, the tag
          # also gets a `srcset`, and `sizes` comes from the preset unless the call gives its own.
          def cloudflare_image_tag(source, widths: nil, preset: nil, **options)
            transformation = options.slice(*OPTIONS)
            attributes = {width: options[:width], height: options[:height]}.compact.merge(options.except(*OPTIONS))
            attributes[:src] = Transform.url(source, preset: preset, **transformation)
            definition = preset ? Transform.preset(preset) : {}
            widths ||= definition[:widths]
            if widths
              attributes[:sizes] ||= definition[:sizes]
              add_srcset(attributes, source, widths, preset, transformation)
            end

            tag(:img, attributes)
          end

          private

          def add_srcset(attributes, source, widths, preset, transformation)
            attributes[:srcset] = Transform.srcset(source, widths: widths, preset: preset, **transformation)
            return if attributes[:sizes]

            ::Rails.logger&.warn("cloudflare_image_tag: add `sizes` when you pass `widths` (#{source}). Without it " \
                                 'the browser assumes the image fills the screen and may load a larger file.')
          end
        end
      end
    end
  end
end
