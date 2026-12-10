module RuboCop
  module Cop
    module Tsubame
      class ScopedLookup < Base
        MSG = "Look up %<model>s through Current.user (Current.user.%<association>s.find(...)) so one user cannot reach another user's records."
        USER_OWNED = { "Entry" => "entries", "Subscription" => "subscriptions", "Folder" => "folders", "UserEntryState" => "user_entry_states" }.freeze
        SHARED_BY_ID = { "Feed" => "feeds" }.freeze
        FINDERS = %i[ find find_by find_by! where all find_each find_sole_by sole first last exists? ].freeze

        def on_send(node)
          receiver = node.receiver
          return unless receiver&.const_type? && FINDERS.include?(node.method_name)

          model = receiver.const_name.delete_prefix("::")
          association = USER_OWNED[model] || (node.method_name == :find && SHARED_BY_ID[model])
          add_offense(node, message: format(MSG, model: model, association: association)) if association
        end
      end
    end
  end
end
