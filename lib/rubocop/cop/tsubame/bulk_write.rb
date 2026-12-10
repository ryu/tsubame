module RuboCop
  module Cop
    module Tsubame
      class BulkWrite < Base
        MSG = "`%<method>s` skips validations, callbacks and `dependent:`, and fails on foreign keys that `dependent:` would have handled. Use the model API, or check the foreign keys and callbacks, cover the case with a test, and add this file to Tsubame/BulkWrite's Exclude in .rubocop.yml."
        RESTRICT_ON_SEND = %i[ delete_all update_all update_column update_columns upsert_all insert_all insert_all! delete_by update_counters ].freeze

        def on_send(node)
          add_offense(node.loc.selector, message: format(MSG, method: node.method_name))
        end
        alias on_csend on_send
      end
    end
  end
end
