# frozen_string_literal: true

require "test_helper"
require_relative "../../support/admin_access_assertions"
require "minitest/mock"

module Admin
  class PagesControllerTest < ActionDispatch::IntegrationTest
    include AdminAccessAssertions

    setup do
      sign_in users(:sean_eshbaugh)
    end

    test "checker outages preserve drafts return 422 and allow retry without modifying the saved page" do
      record = pages(:about)
      original = record.attributes.values_at("body", "style", "script")
      draft = { body: "<p>Keep this draft.</p>", style: "p { color: teal; }", script: "window.retry = true;" }

      SyntaxValidatorProcess.stub(:run, ->(*) { raise SyntaxValidatorProcess::Failure, "checker exceeded deadline" }) do
        patch admin_page_path(record), params: { page: draft }
      end

      assert_response :unprocessable_entity
      assert_select ".flash-message", text: /syntax checker is unavailable/
      assert_select "textarea[name='page[body]']", text: draft[:body]
      assert_select "textarea[name='page[style]']", text: draft[:style]
      assert_select "textarea[name='page[script]']", text: draft[:script]
      assert_equal original, record.reload.attributes.values_at("body", "style", "script")

      patch admin_page_path(record), params: { page: draft }

      assert_response :see_other
      assert_equal draft.values, record.reload.attributes.values_at("body", "style", "script")
    end

    test "JSON null optional text creates and updates a page as empty strings" do
      optional = { style: nil, script: nil, meta_description: nil }

      assert_difference "Page.count", 1 do
        post admin_pages_path, params: { page: optional.merge(title: "Nullable optional page", body: "<p>Original content.</p>") }, as: :json
      end

      assert_response :see_other

      record = Page.find_by!(title: "Nullable optional page")

      assert_equal [ "", "", "" ], record.attributes.values_at("style", "script", "meta_description")

      record.update!(style: "p { color: teal; }", script: "window.pageText = true;", meta_description: "Description")

      patch admin_page_path(record), params: { page: optional.merge(body: "<p>Updated content.</p>") }, as: :json

      assert_response :see_other
      assert_equal [ "", "", "" ], record.reload.attributes.values_at("style", "script", "meta_description")
      assert_equal "<p>Updated content.</p>", record.body
    end

    test "invalid colors return form errors on create and update without changing stored pages" do
      page = pages(:about)
      original_color = page.color
      original_title = page.title

      [ nil, "", "invalid\n#abcdef", "red; background: black" ].each do |color|
        attributes = { title: "Page with invalid color", body: "<p>Keep this body.</p>", color: color }

        assert_no_difference "Page.count" do
          post admin_pages_path, params: { page: attributes }
        end

        assert_response :unprocessable_entity
        assert_select ".flash-message", text: /Color/
        assert_select "input[name='page[title]'][value='Page with invalid color']"
        assert_select "textarea[name='page[body]']", text: "<p>Keep this body.</p>"

        patch admin_page_path(page), params: { page: attributes }

        assert_response :unprocessable_entity
        assert_select ".flash-message", text: /Color/
        assert_equal original_color, page.reload.color
        assert_equal original_title, page.title
      end
    end

    test "guests cannot create update or destroy pages" do
      prepare_admin_access_actor

      record = pages(:about)
      attributes = { title: "Unauthorized page", body: "<p>Unauthorized content.</p>", color: "#abcdef", visible: true }

      [
        [ :post, admin_pages_path, { page: attributes } ],
        [ :patch, admin_page_path(record), { page: attributes } ],
        [ :delete, admin_page_path(record), {} ]
      ].each do |method, path, parameters|
        assert_admin_data_unchanged(record) do
          public_send(method, path, params: parameters)
        end

        assert_redirected_to new_user_session_path
      end
    end

    test "non-admin users cannot create update or destroy pages" do
      prepare_admin_access_actor(users(:casie_clark))

      record = pages(:about)
      attributes = { title: "Unauthorized page", body: "<p>Unauthorized content.</p>", color: "#abcdef", visible: true }

      [
        [ :post, admin_pages_path, { page: attributes } ],
        [ :patch, admin_page_path(record), { page: attributes } ],
        [ :delete, admin_page_path(record), {} ]
      ].each do |method, path, parameters|
        assert_admin_data_unchanged(record) do
          public_send(method, path, params: parameters)
        end

        assert_response :forbidden
      end
    end

    test "should get pages index" do
      get admin_pages_url

      assert_response :ok
    end

    test "should show a page" do
      page = pages(:about)

      get admin_page_url(page)

      assert_response :ok
    end

    test "should not show a page that does not exist" do
      get admin_page_url(id: "does-not-exist")

      assert_response :not_found
    end

    test "should get a new page" do
      get new_admin_page_url

      assert_response :ok
    end

    test "should get a page to edit" do
      page = pages(:about)

      get edit_admin_page_url(page)

      assert_response :ok
    end

    test "should not get a page that does not exist to edit" do
      get edit_admin_page_url(id: "does-not-exist")

      assert_response :not_found
    end

    test "should create a page" do
      assert_difference("Page.count", 1) do
        post admin_pages_url, params: { page: { title: "New Page", body: "Testing 1 2 3" } }
      end

      assert_response :see_other

      assert_redirected_to admin_page_path(Page.chronological.last)
    end

    test "should not create an invalid page" do
      assert_no_difference("Page.count") do
        post admin_pages_url, params: { page: { title: "" } }
      end

      assert_response :unprocessable_entity
    end

    test "should update a page" do
      page = pages(:about)

      patch admin_page_url(page), params: { page: { title: "Updated Page" } }

      page.reload

      assert_equal("Updated Page", page.title)

      assert_response :see_other

      assert_redirected_to edit_admin_page_path(page)

      assert_equal(I18n.t("admin.pages.update.success"), flash[:success])
    end

    test "should not update a page with invalid data" do
      page = pages(:about)

      patch admin_page_url(page), params: { page: { title: "" } }

      assert_response :unprocessable_entity
    end

    test "should not update a page that does not exist" do
      patch admin_page_url(id: "does-not-exist"), params: { page: { title: "Does Not Exist", body: "Page intentionally left blank." } }

      assert_response :not_found
    end

    test "should destroy a page" do
      page = pages(:about)

      assert_difference("Page.count", -1) do
        delete admin_page_url(page)
      end

      assert_response :see_other

      assert_redirected_to admin_pages_path
    end

    test "should not destroy a page that does not exist" do
      delete admin_page_url(id: "does-not-exist")

      assert_response :not_found
    end
  end
end
