module RuboCop
  module Cop
    module Tsubame
      class NetworkErrors < Base
        MSG = "Use Feed::Fetching::NETWORK_ERRORS instead of listing %<names>s. A second, hand-written list drifts and drops failures such as TLS errors and EOF, so those sites crash or get registered as feeds."
        CONNECTION_FAILURES = %w[ Errno::ECONNREFUSED Errno::EHOSTUNREACH Errno::ECONNRESET Errno::ENETUNREACH Errno::ETIMEDOUT OpenSSL::SSL::SSLError EOFError ].freeze
        CANONICAL = :NETWORK_ERRORS

        def on_resbody(node)
          check(node.children.first || node, Array(node.exceptions))
        end

        def on_array(node)
          return if node.parent&.casgn_type? && node.parent.name == CANONICAL
          return if node.parent&.send_type? && node.parent.method?(:freeze) && node.parent.parent&.casgn_type? && node.parent.parent.name == CANONICAL
          return if node.parent&.resbody_type?

          check(node, node.values)
        end

        private
          def check(node, elements)
            names = elements.select(&:const_type?).map { |const| const.source.delete_prefix("::") } & CONNECTION_FAILURES
            add_offense(node, message: format(MSG, names: names.join(", "))) if names.any?
          end
      end
    end
  end
end
