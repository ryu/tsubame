module RuboCop
  module Cop
    module Tsubame
      class NoStringRaise < Base
        MSG = "Raise a named error class (class Feed::FetchError < StandardError), not a bare string. A string raises RuntimeError, which can only be rescued together with programming errors."
        RESTRICT_ON_SEND = %i[ raise fail ].freeze

        def on_send(node)
          return unless node.receiver.nil? && node.first_argument&.type?(:str, :dstr)

          add_offense(node)
        end
      end
    end
  end
end
