require "socket"
require "zlib"

class HttpTestServer
  attr_reader :port

  def initialize(responder)
    @responder = responder
    @server = TCPServer.new("127.0.0.1", 0)
    @port = @server.addr[1]
    @thread = Thread.new { accept_loop }
  end

  def url(path = "/")
    "http://127.0.0.1:#{port}#{path}"
  end

  def stop
    @thread.kill
    @server.close
  end

  private
    def accept_loop
      loop do
        client = @server.accept
        request_line = client.gets.to_s
        headers = {}
        while (line = client.gets) && line != "\r\n"
          name, value = line.split(":", 2)
          headers[name.downcase] = value.to_s.strip
        end
        @responder.call(client, request_line.split[1], headers)
      rescue Errno::EPIPE, Errno::ECONNRESET, IOError
        nil
      ensure
        client&.close
      end
    end
end

module HttpTestServerHelper
  def with_http_server(responder)
    server = HttpTestServer.new(responder)
    yield server
  ensure
    server&.stop
  end

  def write_chunked(client, chunks, content_type:, extra_headers: {}, truncate: false)
    head = { "Content-Type" => content_type, "Transfer-Encoding" => "chunked", "Connection" => "close" }.merge(extra_headers)
    client.write("HTTP/1.1 200 OK\r\n#{head.map { |key, value| "#{key}: #{value}\r\n" }.join}\r\n")
    chunks.each { |chunk| client.write("#{chunk.bytesize.to_s(16)}\r\n#{chunk}\r\n") }
    client.write("0\r\n\r\n") unless truncate
  end

  def gzip(string)
    Zlib.gzip(string)
  end

  def allow_loopback(record)
    record.define_singleton_method(:validate_url_safety!) { |uri| uri.hostname }
    record
  end
end
