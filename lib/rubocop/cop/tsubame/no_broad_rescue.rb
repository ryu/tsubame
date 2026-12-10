module RuboCop
  module Cop
    module Tsubame
      class NoBroadRescue < Base
        MSG = "Rescue the specific errors you expect. Rescuing %<what>s also swallows bugs such as NoMethodError and FrozenError (see docs/adr/0007)."
        BROAD = %w[ Exception StandardError RuntimeError ].freeze

        def on_resbody(node)
          exceptions = node.exceptions
          if exceptions.empty?
            add_offense(node.loc.keyword, message: format(MSG, what: "everything"))
          else
            exceptions.each do |exception|
              name = exception.const_type? ? exception.const_name.delete_prefix("::") : nil
              add_offense(exception, message: format(MSG, what: name)) if BROAD.include?(name)
            end
          end
        end
      end
    end
  end
end
