require "resolv"
require "ipaddr"

class Feed::SsrfError < StandardError; end

module Feed::SsrfProtection
  extend ActiveSupport::Concern

  BLOCKED_IP_RANGES = %w[
    0.0.0.0/8
    10.0.0.0/8
    100.64.0.0/10
    127.0.0.0/8
    169.254.0.0/16
    172.16.0.0/12
    192.0.0.0/24
    192.0.2.0/24
    192.168.0.0/16
    198.18.0.0/15
    198.51.100.0/24
    203.0.113.0/24
    224.0.0.0/4
    240.0.0.0/4
    ::/128
    ::1/128
    64:ff9b::/96
    64:ff9b:1::/48
    100::/64
    2001::/32
    2001:db8::/32
    2002::/16
    fc00::/7
    fe80::/10
    ff00::/8
  ].map { |range| IPAddr.new(range) }.freeze

  class_methods do
    def blocked_ip_address?(ip_addr)
      ip_addr = ip_addr.native if ip_addr.ipv6? && (ip_addr.ipv4_mapped? || ip_addr.ipv4_compat?)
      BLOCKED_IP_RANGES.any? { |range| range.family == ip_addr.family && range.include?(ip_addr) }
    end
  end

  private

  def validate_url_safety!(uri)
    raise Feed::SsrfError, "URL must use HTTP or HTTPS" unless uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)

    ip = Resolv.getaddress(uri.hostname)
    raise Feed::SsrfError, "URL points to private network" if Feed.blocked_ip_address?(IPAddr.new(ip))

    ip
  rescue Resolv::ResolvError, SocketError, IPAddr::InvalidAddressError
    raise Feed::SsrfError, "Cannot resolve hostname"
  end
end
