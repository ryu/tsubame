module RuboCop
  module Cop
    module Tsubame
      class PreferEmptyCase < Base
        MSG = "Use an expression-less `case` for multiple conditions instead of `if`/`elsif`."

        def on_if(node)
          return if node.elsif? || node.ternary? || node.modifier_form?

          add_offense(node.loc.keyword) if node.elsif_conditional?
        end
      end
    end
  end
end
