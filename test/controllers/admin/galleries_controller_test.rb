# frozen_string_literal: true

require "test_helper"
require_relative "../../support/admin_access_assertions"

module Admin
  class GalleriesControllerTest < ActionDispatch::IntegrationTest
    include AdminAccessAssertions

    setup do
      attach_images_to_pictures!

      sign_in users(:sean_eshbaugh)
    end

    test "guests cannot create update or destroy galleries" do
      prepare_admin_access_actor

      record = galleries(:salt_plains)
      attributes = { name: "Unauthorized gallery", description: "<p>Unauthorized gallery.</p>", order: 0, visible: true }

      [
        [ :post, admin_galleries_path, { gallery: attributes } ],
        [ :patch, admin_gallery_path(record), { gallery: attributes } ],
        [ :delete, admin_gallery_path(record), {} ]
      ].each do |method, path, parameters|
        assert_admin_data_unchanged(record) do
          public_send(method, path, params: parameters)
        end

        assert_redirected_to new_user_session_path
      end
    end

    test "non-admin users cannot create update or destroy galleries" do
      prepare_admin_access_actor(users(:casie_clark))

      record = galleries(:salt_plains)
      attributes = { name: "Unauthorized gallery", description: "<p>Unauthorized gallery.</p>", order: 0, visible: true }

      [
        [ :post, admin_galleries_path, { gallery: attributes } ],
        [ :patch, admin_gallery_path(record), { gallery: attributes } ],
        [ :delete, admin_gallery_path(record), {} ]
      ].each do |method, path, parameters|
        assert_admin_data_unchanged(record) do
          public_send(method, path, params: parameters)
        end

        assert_response :forbidden
      end
    end

    test "should get galleries index" do
      get admin_galleries_url

      assert_response :ok
    end

    test "should show a gallery" do
      gallery = galleries(:salt_plains)

      get admin_gallery_url(gallery)

      assert_response :ok
    end

    test "should not show a gallery that does not exist" do
      get admin_gallery_url(id: "does-not-exist")

      assert_response :not_found
    end

    test "should get a new gallery" do
      get new_admin_gallery_url

      assert_response :ok
    end

    test "should get a gallery to edit" do
      gallery = galleries(:salt_plains)

      get edit_admin_gallery_url(gallery)

      assert_response :ok
    end

    test "should not get a gallery that does not exist to edit" do
      get edit_admin_gallery_url(id: "does-not-exist")

      assert_response :not_found
    end

    test "should create a gallery" do
      assert_difference("Gallery.count", 1) do
        post admin_galleries_url, params: { gallery: { name: "New Gallery", description: "Testing 1 2 3", order: 0, visible: true } }
      end

      assert_response :see_other

      assert_redirected_to admin_gallery_path(Gallery.chronological.last)
    end

    test "should not create an invalid gallery" do
      assert_no_difference("Gallery.count") do
        post admin_galleries_url, params: { gallery: { description: "Name Intentionally Left Blank" } }
      end

      assert_response :unprocessable_entity
    end

    test "should update a gallery" do
      gallery = galleries(:salt_plains)

      patch admin_gallery_url(gallery), params: { gallery: { name: "Updated Gallery" } }

      gallery.reload

      assert_equal("Updated Gallery", gallery.name)

      assert_response :see_other

      assert_redirected_to edit_admin_gallery_path(gallery)

      assert_equal(I18n.t("admin.galleries.update.success"), flash[:success])
    end

    test "should not update a gallery with invalid data" do
      gallery = galleries(:salt_plains)

      patch admin_gallery_url(gallery), params: { gallery: { name: "A" * 65536 } }

      assert_response :unprocessable_entity
    end

    test "should not update a gallery that does not exist" do
      patch admin_gallery_url(id: "does-not-exist"), params: { gallery: { name: "Does Not Exist", description: "Gallery intentionally left blank." } }

      assert_response :not_found
    end

    test "should destroy a gallery" do
      gallery = galleries(:salt_plains)

      assert_difference("Gallery.count", -1) do
        delete admin_gallery_url(gallery)
      end

      assert_response :see_other

      assert_redirected_to admin_galleries_path
    end

    test "should not destroy a gallery that does not exist" do
      delete admin_gallery_url(id: "does-not-exist")

      assert_response :not_found
    end

    test "invalid membership edits return 422 and preserve the stored gallery" do
      gallery = galleries(:salt_plains)
      original = gallery.gallery_pictures.order(:id).pluck(:id, :picture_id, :featured, :order)
      invalid_edits = [
        [ { picture_id: pictures(:conney).id } ],
        [ { id: gallery_pictures(:cowboy).id, featured: true } ],
        [ { id: gallery_pictures(:cowboy).id, order: -1 } ]
      ]

      invalid_edits.each do |memberships|
        patch admin_gallery_path(gallery), params: { gallery: { name: "Unsaved gallery name", gallery_pictures_attributes: memberships } }

        assert_response :unprocessable_entity
        assert_select "input[name='gallery[name]'][value='Unsaved gallery name']"
        assert_equal "Salt Plains", gallery.reload.name
        assert_equal original, gallery.gallery_pictures.reload.order(:id).pluck(:id, :picture_id, :featured, :order)
      end
    end
  end
end
