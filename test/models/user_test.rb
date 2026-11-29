# frozen_string_literal: true

require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "creating a user without selected roles assigns only the default member role" do
    user = User.create!(
      first_name: "Default", last_name: "Member", email: "default-member@example.test",
      password: "model-test-password", password_confirmation: "model-test-password"
    )

    assert_equal [ roles(:user).id ], user.reload.roles.ids
  end

  test "creation preserves explicitly selected roles without adding another default role" do
    [ [ roles(:admin) ], [ roles(:admin), roles(:user) ] ].each_with_index do |selected_roles, index|
      user = User.create!(
        first_name: "Selected", last_name: "Roles", email: "selected-roles-#{index}@example.test",
        password: "model-test-password", password_confirmation: "model-test-password",
        roles: selected_roles
      )

      assert_equal selected_roles.map(&:id).sort, user.reload.roles.ids.sort
    end
  end

  test "email normalization and same-record case edits preserve existing passwords" do
    user = User.create!(first_name: "Mixed", last_name: "Email", email: "  Mixed.Email@Example.TEST ", password: "original-email-password")

    assert_equal "mixed.email@example.test", user.reload.email

    password = user.encrypted_password

    user.update!(email: " MIXED.EMAIL@EXAMPLE.TEST ")
    user.update!(last_name: "Updated")

    assert_equal "mixed.email@example.test", user.reload.email
    assert_equal password, user.encrypted_password
    assert user.valid_password?("original-email-password")
  end

  test "case-insensitive validation catches historical uppercase emails on create and update" do
    owner = users(:sean_eshbaugh)
    owner.update_columns(email: "LEGACY.OWNER@EXAMPLE.TEST")
    copy = User.new(first_name: "Duplicate", last_name: "Email", email: " legacy.owner@example.test ", password: "duplicate-email-password")

    assert_not copy.save
    assert copy.errors.added?(:email, :taken, value: "legacy.owner@example.test")

    member = users(:casie_clark)
    original_email = member.email

    assert_not member.update(email: " LEGACY.OWNER@EXAMPLE.TEST ")
    assert member.errors.added?(:email, :taken, value: "legacy.owner@example.test")
    assert_equal original_email, member.reload.email
    assert owner.update(email: " legacy.owner@example.test "), owner.errors.full_messages.join(", ")
    assert_equal "legacy.owner@example.test", owner.reload.email
  end

  test "database rejects case variants of email on raw inserts and updates" do
    owner = users(:sean_eshbaugh)
    attributes = owner.attributes.slice(*User.column_names).except("id").merge("email" => owner.email.upcase, "slug" => "raw-email-duplicate")

    assert_raises ActiveRecord::RecordNotUnique do
      User.transaction(requires_new: true) { User.insert_all!([ attributes ]) }
    end

    assert_raises ActiveRecord::RecordNotUnique do
      User.transaction(requires_new: true) { users(:casie_clark).update_columns(email: owner.email.upcase) }
    end
  end
end
