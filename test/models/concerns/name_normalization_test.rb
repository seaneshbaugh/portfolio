# frozen_string_literal: true

require "test_helper"

class NameNormalizationTest < ActiveSupport::TestCase
  teardown do
    @created_pictures&.each { |picture| picture.image.purge if picture.persisted? }
  end

  test "CMS identities strip surrounding whitespace before saving and slugging without changing source content" do
    title = " \tMixed  Case\r\n"
    body = " \n<p>Keep  this spacing.</p>\n "
    records = [
      Page.create!(title: title, body: body, style: " p { color: teal; } ", script: " window.nameTest = true; "),
      Post.create!(title: title, body: body, user: users(:sean_eshbaugh)),
      Gallery.create!(name: title, description: body)
    ]

    records.each do |record|
      field = record.is_a?(Gallery) ? :name : :title

      assert_equal "Mixed  Case", record.reload.public_send(field)
      assert_equal "mixed-case", record.slug
      assert_equal record.id, record.class.friendly.find(record.slug).id
      assert_equal body, record.public_send(record.is_a?(Gallery) ? :description : :body)
    end

    assert_equal " p { color: teal; } ", records.first.style
    assert_equal " window.nameTest = true; ", records.first.script
  end

  test "case insensitive duplicates produce model errors after surrounding whitespace is removed" do
    [ [ pages(:about), :title ], [ posts(:first_post), :title ], [ galleries(:salt_plains), :name ] ].each do |original, field|
      copy = original.dup
      copy.slug = nil

      copy.public_send("#{field}=", " \t#{original.public_send(field).upcase}\n")

      assert_not copy.save
      assert copy.errors.added?(field, :taken, value: original.public_send(field).upcase)
      assert_equal 1, original.class.where("lower(#{field}) = lower(?)", original.public_send(field)).count
    end
  end

  test "same record case edits and whitespace only edits remain valid" do
    [ [ pages(:about), :title ], [ posts(:first_post), :title ], [ galleries(:salt_plains), :name ] ].each do |record, field|
      original_slug = record.slug

      assert record.update(field => " \t#{record.public_send(field)}\n"), record.errors.full_messages.join(", ")
      assert_equal original_slug, record.reload.slug

      changed_case = record.public_send(field).swapcase

      assert record.update(field => " #{changed_case} "), record.errors.full_messages.join(", ")
      assert_equal changed_case, record.reload.public_send(field)
      assert_equal record.id, record.class.friendly.find(record.slug).id
    end
  end

  test "picture title normalization works with explicit titles and filename fallback" do
    explicit = uploaded_picture(" \tA  chosen Title\n", "ignored.jpg")
    fallback = uploaded_picture(" \t\n", "  Summer  Day .JPG")

    assert_equal "A  chosen Title", explicit.reload.title
    assert_equal "Summer  Day", fallback.reload.title
    assert_equal explicit.id, Picture.friendly.find(explicit.slug).id
    assert_equal fallback.id, Picture.friendly.find(fallback.slug).id
  end

  test "user names normalize before slugging and personal names and picture titles remain nonunique" do
    users = 2.times.map do |index|
      User.create!(first_name: " \tShared  First\n", last_name: " Last ", email: "shared-name-#{index}@example.test", password: "normalization-password")
    end

    users.each do |user|
      assert_equal [ "Shared  First", "Last" ], user.reload.attributes.values_at("first_name", "last_name")
      assert_equal user.id, User.friendly.find(user.slug).id
    end

    assert_equal 2, users.map(&:slug).uniq.size

    pictures = 2.times.map { uploaded_picture(" Shared  Title ", "sample.jpg") }

    assert_equal [ "Shared  Title", "Shared  Title" ], pictures.map { |picture| picture.reload.title }
    assert_equal 2, pictures.map(&:slug).uniq.size
  end

  test "unrelated edits preserve existing slugs across all five models" do
    attach_images_to_pictures!
    [
      [ pages(:about), { body: "<p>Updated content.</p>" } ],
      [ posts(:first_post), { body: "<p>Updated content.</p>" } ],
      [ galleries(:salt_plains), { description: "<p>Updated description.</p>" } ],
      [ pictures(:conney), { caption: "Updated caption" } ],
      [ users(:casie_clark), { email: "new-member-email@example.test" } ]
    ].each do |record, attributes|
      slug = record.slug

      record.update!(attributes)

      assert_equal slug, record.reload.slug
      assert_equal record.id, record.class.friendly.find(slug).id
    end
  end

  test "database identity indexes reject case variants when validations are bypassed" do
    [ [ pages(:about), :title ], [ posts(:first_post), :title ], [ galleries(:salt_plains), :name ] ].each do |record, field|
      attributes = record.attributes.slice(*record.class.column_names).except("id").merge(field.to_s => record.public_send(field).upcase, "slug" => "raw-duplicate-#{record.class.name.downcase}")

      assert_raises ActiveRecord::RecordNotUnique do
        ApplicationRecord.transaction(requires_new: true) { record.class.insert_all!([ attributes ]) }
      end
    end
  end

  test "database requires nonblank names and slugs and unique user and picture slugs" do
    {
      pages(:about) => [ :title, :slug ], posts(:first_post) => [ :title, :slug ],
      galleries(:salt_plains) => [ :name, :slug ], pictures(:conney) => [ :title, :slug ],
      users(:sean_eshbaugh) => [ :first_name, :last_name, :slug ]
    }.each do |record, fields|
      fields.each do |field|
        assert_raises ActiveRecord::StatementInvalid do
          ApplicationRecord.transaction(requires_new: true) { record.update_columns(field => " \t\n") }
        end
      end
    end

    [ [ users(:casie_clark), users(:sean_eshbaugh) ], [ pictures(:cowboy), pictures(:conney) ] ].each do |record, other|
      assert_raises ActiveRecord::NotNullViolation do
        ApplicationRecord.transaction(requires_new: true) { record.update_columns(slug: nil) }
      end

      assert_raises ActiveRecord::RecordNotUnique do
        ApplicationRecord.transaction(requires_new: true) { record.update_columns(slug: other.reload.slug) }
      end
    end
  end

  private

  def uploaded_picture(title, filename)
    @created_pictures ||= []
    picture = Picture.new(title: title)

    @created_pictures << picture

    File.open(fixture_file_path("conney-the-corgi.jpg")) do |file|
      picture.image.attach(io: file, filename: filename, content_type: "image/jpeg")

      picture.save!
    end

    picture
  end
end
