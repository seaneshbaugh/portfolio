# frozen_string_literal: true

require "test_helper"

class OptionalTextNormalizationTest < ActiveSupport::TestCase
  teardown do
    @picture.image.purge if @picture&.persisted? && @picture.image.attached?
  end

  test "explicit nil optional text saves as empty strings on creation and updates" do
    optional_records.each do |record, values|
      empty_values = values.transform_values { nil }

      record.assign_attributes(empty_values)
      record.save!

      assert_equal values.transform_values { "" }, record.reload.attributes.symbolize_keys.slice(*values.keys)

      record.update!(values)

      assert_equal values, record.reload.attributes.symbolize_keys.slice(*values.keys)

      record.update!(empty_values)

      assert_equal values.transform_values { "" }, record.reload.attributes.symbolize_keys.slice(*values.keys)
    end
  end

  test "editor source whitespace and in-place edits to normalized text are preserved" do
    [ pages(:about), posts(:first_post) ].each do |record|
      source = { body: " \n<p>Keep  these spaces.</p>\n ", style: " \np { color: teal; }\n ", script: " \nwindow.sourceSpacing = true;\n " }

      record.update!(source)

      assert_equal source, record.reload.attributes.symbolize_keys.slice(*source.keys)

      record.style = nil
      record.style << " p { color: blue; } "
      record.save!

      assert_equal " p { color: blue; } ", record.reload.style
    end
  end

  test "short nonblank posts and link labels save while required fields remain required" do
    post = posts(:first_post)
    link = links(:seaneshbaugh)
    post.update!(body: "a")
    link.update!(text: "Go")

    assert_equal "a", post.reload.body
    assert_equal "Go", link.reload.text

    [ [ pages(:about), :body ], [ post, :body ], [ link, :text ] ].each do |record, field|
      record.public_send("#{field}=", nil)

      assert_not record.save
      assert record.errors.added?(field, :blank)
      assert_nil record.public_send(field)
    end
  end

  test "CMS source limits count characters and reject values beyond 1048576 characters" do
    limit = 1_048_576

    [ pages(:about), posts(:first_post) ].each do |record|
      # Blank CSS/JS bypass syntax subprocesses; multibyte body text distinguishes
      # the intended character limit from a byte limit without writing big rows.
      record.assign_attributes(body: "é" * limit, style: " " * limit, script: " " * limit)

      assert record.valid?, record.errors.full_messages.join(", ")
      assert_operator record.body.bytesize, :>, limit

      %i[body style script].each do |field|
        boundary = record.public_send(field)

        record.public_send("#{field}=", boundary + (field == :body ? "x" : " "))

        assert_not record.valid?
        assert record.errors.added?(field, :too_long, count: limit)
        record.public_send("#{field}=", boundary)
      end
    end
  end

  private

  def optional_records
    @picture = Picture.new(title: "Optional metadata picture")

    @picture.image.attach(io: StringIO.new(File.binread(fixture_file_path("conney-the-corgi.jpg"))), filename: "optional.jpg", content_type: "image/jpeg")

    metadata = { style: " \np { color: teal; }\n ", script: " \nwindow.optionalText = true;\n ", meta_description: "  Description\n", meta_keywords: "  one, two\n" }

    [
      [ Page.new(title: "Optional text page", body: "<p>Page body.</p>"), metadata ],
      [ Post.new(title: "Optional text post", body: "<p>Post body.</p>", user: users(:sean_eshbaugh)), metadata ],
      [ Gallery.new(name: "Optional text gallery"), { description: " \n<p>Gallery  description.</p>\n " } ],
      [ @picture, { alt_text: "  Alternative text  ", caption: " \nCaption  text\n " } ],
      [ Link.new(text: "Go", url: "https://example.test/", published_at: Time.current), { description: " \nLink  description\n " } ]
    ]
  end
end
