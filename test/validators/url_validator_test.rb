# frozen_string_literal: true

require "test_helper"

class UrlValidatorTest < ActiveSupport::TestCase
  class UrlRecord
    include ActiveModel::Model

    attr_accessor :url

    validates :url, url: true
  end

  class HttpsRecord
    include ActiveModel::Model

    attr_accessor :url

    validates :url, url: { allowed_schemes: [ :HTTPS ], message: "must use HTTPS" }
  end

  class OptionalUrlRecord < UrlRecord
    clear_validators!

    validates :url, url: { allow_blank: true }
  end

  test "host-based URLs support ordinary authorities schemes escapes and fragments" do
    [
      "http://example.test", "HTTPS://example.test:8443/path?q=a%20b#section", "http://localhost:3000/",
      "https://[::1]/path", "ftp://user:password@example.test:21/photos/file.jpg",
      "https://xn--bcher-kva.example/%E2%9C%93"
    ].each { |url| assert UrlRecord.new(url: url).valid?, url }
  end

  test "mailto supports recipients query recipients and percent-encoded subject and body" do
    [
      "mailto:owner@example.test", "MAILTO:owner+photos@example.test",
      "mailto:one@example.test,two@example.test", "mailto:owner%2Bphotos@example.test",
      "mailto:?to=owner%40example.test", "mailto:?cc=one@example.test&bcc=two@example.test",
      "mailto:owner@example.test?subject=Hello%20there&body=First%0D%0ASecond",
      "mailto:owner@example.test?subject=C++&cc=one@example.test%2Ctwo@example.test",
      "mailto:owner@xn--bcher-kva.example?subject=%E2%9C%93&X-Reference=portfolio"
    ].each { |url| assert UrlRecord.new(url: url).valid?, url }
  end

  test "malformed mailboxes headers escapes and unsupported schemes are rejected" do
    [
      "javascript:alert(1)", "data:text/html,hello", "file:///etc/passwd", "//example.test/path", "relative/path",
      "https://", "http:///path", "https://example.test:65536/", "https://example.test/%ZZ",
      " https://example.test/", "https://example.test/\n", "https://bücher.example/",
      "mailto:", "mailto:owner", "mailto:@example.test", "mailto:owner@", "mailto:owner@example..test",
      "mailto:.owner@example.test", "mailto:owner.@example.test", "mailto:ow..ner@example.test",
      "mailto:owner@example.test,", "mailto:one@example.test,,two@example.test", "mailto:one@example.test;two@example.test",
      "mailto:owner@example.test#fragment", "mailto:?subject=Hello", "mailto:?to=not-an-address",
      "mailto:owner@example.test?cc=", "mailto:owner@example.test?subject", "mailto:owner@example.test?=value",
      "mailto:owner@example.test?subject=bad%ZZ", "mailto:owner@example.test?subject=bad%0D%0Aheader",
      "mailto:owner@example.test?subject=%FF", "mailto:owner@example.test?body=%FF", "mailto:owner@example.test?subject=a=b",
      "mailto:%22quoted%20name%22@example.test", "mailto:owner@example.test?to=bad..address@example.test"
    ].each do |url|
      record = UrlRecord.new(url: url)

      assert_not record.valid?, url
      assert record.errors.added?(:url, :invalid), url
    end
  end

  test "wrong types and blank strings add errors without raising" do
    [ nil, "", " ", 123, [], {}, Object.new, URI("https://example.test") ].each do |value|
      record = UrlRecord.new(url: value)

      assert_not record.valid?, value.inspect
      assert record.errors.added?(:url, :invalid)
    end
  end

  test "allow_blank remains available to callers with optional URLs" do
    [ nil, "", " " ].each { |value| assert OptionalUrlRecord.new(url: value).valid? }

    assert_not OptionalUrlRecord.new(url: "javascript:alert(1)").valid?
  end

  test "configured schemes narrow support and preserve custom messages" do
    assert HttpsRecord.new(url: "hTtPs://example.test").valid?

    %w[http://example.test ftp://example.test mailto:owner@example.test].each do |url|
      record = HttpsRecord.new(url: url)

      assert_not record.valid?
      assert_includes record.errors[:url], "must use HTTPS"
    end
  end
end
