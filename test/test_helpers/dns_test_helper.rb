module DnsTestHelper
  def with_resolved_address(host, address)
    original = Resolv.method(:getaddress)
    Resolv.define_singleton_method(:getaddress) { |name| name == host ? address : original.call(name) }
    yield
  ensure
    Resolv.define_singleton_method(:getaddress, original)
  end
end
