module Cloudflare
  module Image
    module Transform
      module Rails
        # For your own tests. Transformations are off in the test environment, so use this to see
        # the transformed images a page produces.
        module TestHelper
          def with_transformations
            configuration = Transform.configuration
            previous = configuration.enabled
            configuration.enabled = true
            yield
          ensure
            configuration.enabled = previous
          end
        end
      end
    end
  end
end
