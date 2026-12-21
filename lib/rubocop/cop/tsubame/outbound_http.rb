module RuboCop
  module Cop
    module Tsubame
      class OutboundHttp < Base
        MSG = "Open outbound connections only in Feed::Fetching#build_http(uri, resolved_ip), and get resolved_ip from validate_url_safety! so every request passes the SSRF check (docs/adr/0015-ssrf-two-layers.md)."
        GATEWAY = :build_http
        CLIENTS = %w[ Faraday HTTParty HTTPX Excon RestClient Typhoeus HTTP ].freeze

        def_node_matcher :net_http_call?, <<~PATTERN
          (send (const (const {nil? cbase} :Net) :HTTP) {:new :start :get :get_response :post :post_form :get_print} ...)
        PATTERN

        def_node_matcher :uri_open?, <<~PATTERN
          (send (const {nil? cbase} :URI) :open ...)
        PATTERN

        def_node_matcher :open_uri_require?, <<~PATTERN
          (send nil? {:require :require_relative} (str "open-uri"))
        PATTERN

        def on_send(node)
          return unless net_http_call?(node) || uri_open?(node) || open_uri_require?(node)
          return if node.each_ancestor(:def).first&.method_name == GATEWAY

          add_offense(node)
        end

        def on_const(node)
          add_offense(node) if node.namespace.nil? && CLIENTS.include?(node.short_name.to_s)
        end
      end
    end
  end
end
