module Cloudflare
  module Image
    module Transform
      module Rails
        # Adds Rails settings to the base gem's configuration, so one `configure` block holds them all.
        module ConfigurationExtension
          REJECTED_SOURCES = %i[raise original].freeze

          # What the image tag does when the gem refuses a source. `:raise` raises the error. `:original`
          # renders the image as it was given, without transformations.
          def rejected_sources
            @rejected_sources || :raise
          end

          def rejected_sources=(value)
            unless REJECTED_SOURCES.include?(value)
              raise ConfigurationError, "rejected_sources must be one of #{REJECTED_SOURCES.inspect}"
            end

            @rejected_sources = value
          end
        end

        Transform::Configuration.include(ConfigurationExtension)
      end
    end
  end
end
