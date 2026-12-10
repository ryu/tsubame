module RuboCop
  module Cop
    module Tsubame
      class SpaceInsidePercentArrayBrackets < Base
        extend AutoCorrector

        MSG = "Put a space inside the brackets of %i[ ] and %w[ ]."

        def on_array(node)
          return unless node.percent_literal? && node.source.match?(/\A%[iwIW]\[/)

          inner = node.source[3...-1]
          return if inner.strip.empty? || (inner.match?(/\A\s/) && inner.match?(/\s\z/))

          add_offense(node) do |corrector|
            corrector.replace(node, "#{node.source[0, 3]} #{inner.strip} ]")
          end
        end
      end
    end
  end
end
