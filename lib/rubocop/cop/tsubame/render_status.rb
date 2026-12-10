module RuboCop
  module Cop
    module Tsubame
      class RenderStatus < Base
        MSG = "Pass `status:` when rendering a template from `%<action>s`. Turbo Drive ignores a 200 response to a form submission, so re-rendered forms need :unprocessable_entity."
        RESTRICT_ON_SEND = %i[ render ].freeze
        SAFE_ACTIONS = %i[ index show new edit ].freeze

        def on_send(node)
          return unless node.receiver.nil? && node.first_argument&.type?(:sym, :str)
          return if status_given?(node)

          action = node.each_ancestor(:def).first&.method_name
          return if action.nil? || SAFE_ACTIONS.include?(action)

          add_offense(node, message: format(MSG, action: action))
        end

        private
          def status_given?(node)
            node.arguments.any? { |argument| argument.hash_type? && argument.keys.any? { |key| key.sym_type? && key.value == :status } }
          end
      end
    end
  end
end
