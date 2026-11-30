# frozen_string_literal: true

require "test_helper"

class LinkTest < ActiveSupport::TestCase
  test "supported schemes save without rewriting their escaped URL components" do
    record = links(:seaneshbaugh)
    [
      "HTTP://example.test/path?q=C%2B%2B#section", "ftp://example.test/photos/image.jpg",
      "mailto:owner+photos@example.test?subject=C++&body=Hello%0D%0AWorld&cc=second@example.test"
    ].each do |url|
      record.update!(url: url)

      assert_equal url, record.reload.url
    end
  end

  test "URLs are required and limited to 2048 characters" do
    record = links(:seaneshbaugh)
    prefix = "https://example.test/"
    boundary = prefix + "a" * (2048 - prefix.length)

    record.update!(url: boundary)

    assert_equal boundary, record.reload.url
    assert_not record.update(url: boundary + "a")
    assert record.errors.added?(:url, :too_long, count: 2048)
    assert_equal boundary, record.reload.url

    [ nil, "", " " ].each do |url|
      assert_not record.update(url: url)
      assert record.errors.added?(:url, :blank)

      record.reload
    end
  end
end
