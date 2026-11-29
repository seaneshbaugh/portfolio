# frozen_string_literal: true

require "test_helper"

class GalleryTest < ActiveSupport::TestCase
  test "duplicate new and existing memberships return nested validation errors without saving" do
    picture = pictures(:conney)
    gallery = Gallery.new(name: "Duplicate new pictures", gallery_pictures_attributes: [ { picture_id: picture.id }, { picture_id: picture.id } ])

    assert_no_difference [ "Gallery.count", "GalleryPicture.count" ] do
      assert_not gallery.save
    end

    assert gallery.errors.full_messages.any? { |message| message.include?("has already been added") }
    assert_equal 2, gallery.gallery_pictures.size

    gallery = galleries(:salt_plains)
    gallery.assign_attributes(name: "Rejected edit", gallery_pictures_attributes: [ { picture_id: picture.id } ])

    assert_not gallery.save
    assert_equal "Salt Plains", Gallery.find(gallery.id).name
    assert_equal 2, GalleryPicture.where(gallery_id: gallery.id).count
  end

  test "multiple featured nested memberships are rejected including hidden ones" do
    gallery = Gallery.new(name: "Too many featured pictures", gallery_pictures_attributes: [
      { picture_id: pictures(:conney).id, featured: true, visible: false },
      { picture_id: pictures(:cowboy).id, featured: true }
    ])

    assert_not gallery.save
    assert gallery.errors.full_messages.any? { |message| message.include?("has already been selected") }
    assert_not gallery.persisted?
  end

  test "featured promotion works before demotion in nested collection order" do
    gallery = galleries(:salt_plains)
    old_featured = gallery_pictures(:conney)
    promoted = gallery_pictures(:cowboy)
    gallery.gallery_pictures = [ promoted, old_featured ]

    assert gallery.update(gallery_pictures_attributes: [ { id: promoted.id, featured: true }, { id: old_featured.id, featured: false } ]), gallery.errors.full_messages.join(", ")
    assert promoted.reload.featured?
    assert_not old_featured.reload.featured?
    assert_equal pictures(:cowboy), gallery.reload.featured_picture
  end

  test "removing and replacing the same featured picture works regardless of submitted order" do
    gallery = galleries(:salt_plains)
    old = gallery_pictures(:conney)

    assert gallery.update(gallery_pictures_attributes: [
      { picture_id: old.picture_id, featured: true, order: 8 },
      { id: old.id, _destroy: true }
    ]), gallery.errors.full_messages.join(", ")

    replacement = gallery.gallery_pictures.reload.find_by!(picture_id: old.picture_id)

    assert_not_equal old.id, replacement.id
    assert replacement.featured?
    assert_equal 8, replacement.order
  end

  test "failed edits preserve membership removals and featured state in the database" do
    gallery = galleries(:salt_plains)
    before = gallery.gallery_pictures.order(:id).pluck(:id, :picture_id, :featured, :order)
    gallery.assign_attributes(name: "", gallery_pictures_attributes: [
      { id: gallery_pictures(:conney).id, _destroy: true },
      { picture_id: pictures(:conney).id, featured: true, order: 9 }
    ])

    assert_not gallery.save
    assert_equal before, GalleryPicture.where(gallery_id: gallery.id).order(:id).pluck(:id, :picture_id, :featured, :order)
    assert gallery.gallery_pictures.any?(&:marked_for_destruction?)
    assert_equal 9, gallery.gallery_pictures.detect(&:new_record?).order
  end

  test "current database memberships cannot be hidden by stale loaded associations" do
    gallery = galleries(:salt_plains)

    gallery.gallery_pictures.load

    GalleryPicture.where(gallery_id: gallery.id).update_all(featured: false)

    gallery_pictures(:cowboy).update!(featured: true)

    gallery.assign_attributes(gallery_pictures_attributes: [ { id: gallery_pictures(:conney).id, featured: true, order: 7 } ])

    assert_not gallery.save
    assert gallery.errors.full_messages.any? { |message| message.include?("has already been selected") }
    assert gallery_pictures(:cowboy).reload.featured?
  end

  test "database rejects invalid ordering duplicate memberships and multiple featured rows" do
    [ pages(:about), galleries(:salt_plains), gallery_pictures(:conney) ].each do |record|
      assert_raises ActiveRecord::StatementInvalid do
        ApplicationRecord.transaction(requires_new: true) { record.update_columns(order: -1) }
      end
    end

    attributes = gallery_pictures(:cowboy).attributes.except("id")

    assert_raises ActiveRecord::RecordNotUnique do
      ApplicationRecord.transaction(requires_new: true) { GalleryPicture.insert_all!([ attributes ]) }
    end

    assert_raises ActiveRecord::RecordNotUnique do
      ApplicationRecord.transaction(requires_new: true) { gallery_pictures(:cowboy).update_columns(featured: true, visible: false) }
    end
  end

  test "tied and noncontiguous ordering values remain legal" do
    gallery = galleries(:salt_plains)

    assert gallery.update(gallery_pictures_attributes: gallery.gallery_pictures.map { |membership| { id: membership.id, order: 7 } })
    assert_equal [ 7, 7 ], gallery.gallery_pictures.reload.pluck(:order)
  end
end
