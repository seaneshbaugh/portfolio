require "application_system_test_case"

module Admin
  class UsersTest < ApplicationSystemTestCase
    setup { sign_in users(:sean_eshbaugh) }

    test "case-insensitive email conflicts reject create and edit without changing stored accounts" do
      owner = users(:sean_eshbaugh)
      member = users(:casie_clark)
      original_email = member.email

      visit new_admin_user_path

      fill_in "First Name", with: "Duplicate"
      fill_in "Last Name", with: "Email"
      fill_in "Email", with: " #{owner.email.upcase} "
      fill_in "Password", with: "email-conflict-password", exact: true
      fill_in "Confirm Password", with: "email-conflict-password"

      click_button "Submit"

      assert_text "Email has already been taken"
      assert_equal 2, User.count
      assert_field "First Name", with: "Duplicate"

      visit edit_admin_user_path(member)

      fill_in "Email", with: " #{owner.email.upcase} "

      click_button "Submit"

      assert_text "Email has already been taken"
      assert_equal original_email, member.reload.email

      fill_in "Email", with: " Corrected.Member@Example.TEST "

      click_button "Submit"

      assert_current_path edit_admin_user_path(member)
      assert_equal "corrected.member@example.test", member.reload.email
    end

    test "role sorting and filtering survive pagination without duplicating multi-role users" do
      members = 27.times.map do |index|
        User.create!(
          first_name: "Paging",
          last_name: "Member #{index.to_s.rjust(2, '0')}",
          email: "role-paging-#{index}@example.test",
          password: "paging-test-password",
          password_confirmation: "paging-test-password"
        ).tap { |user| user.add_role(:user) }
      end

      multi_role = members.last
      multi_role.add_role(:admin)

      visit admin_users_path

      fill_in "q_first_name_or_last_name_cont", with: "Paging"
      fill_in "q_email_cont", with: "role-paging-"

      select "User", from: "q_roles_name_eq"

      click_button "Search"

      assert_no_link users(:casie_clark).full_name, href: admin_user_path(users(:casie_clark))
      assert_selector "tr.user", count: 25

      within "th.user-role" do
        click_link "Roles"
      end

      # The multi-role user sorts under Admin even though the filter matches User.
      assert_selector "tbody tr.user:first-child td.user-name", text: multi_role.full_name
      assert_user_paging_filters

      within find("tr.user", text: multi_role.email) do
        assert_selector "td.user-roles", text: /Admin/
        assert_selector "td.user-roles", text: /User/
      end

      first_page = displayed_user_paths

      find(".pagination a[rel='next']").click

      assert_selector ".pagination [aria-current='page']", exact_text: "2"
      assert_selector "tr.user", count: 2
      assert_user_paging_filters
      second_page = displayed_user_paths

      all_paths = first_page + second_page
      expected_order = [ multi_role, *members.first(26) ].map { |user| admin_user_path(user) }

      assert_equal expected_order, all_paths
      assert_equal all_paths.uniq, all_paths

      find(".pagination a[rel='prev']").click

      assert_selector ".pagination [aria-current='page']", exact_text: "1"
      assert_selector "tr.user", count: 25
      assert_user_paging_filters
      assert_equal first_page, displayed_user_paths
    end

    test "a rejected user edit retains names email and roles without changing stored credentials" do
      member = users(:casie_clark)
      member.update!(password: "original-member-password")
      original_attributes = member.reload.attributes.slice(*User.column_names)
      original_roles = member.roles.order(:id).ids

      visit edit_admin_user_path(member)

      fill_in "First Name", with: "Recovered"
      fill_in "Last Name", with: "Member"
      fill_in "Email", with: "recovered.member@example.test"
      uncheck "user_role_ids_#{roles(:user).id}", allow_label_click: true
      check "user_role_ids_#{roles(:admin).id}", allow_label_click: true
      fill_in "user_password", with: "replacement-member-password"
      fill_in "user_password_confirmation", with: "mismatched-member-password"
      click_button "Submit"

      assert_text "Confirm Password doesn't match Password"
      assert_equal original_attributes, member.reload.attributes.slice(*User.column_names)
      assert_equal original_roles, member.roles.order(:id).ids
      assert member.valid_password?("original-member-password")
      assert_not member.valid_password?("replacement-member-password")
      assert_field "user_first_name", with: "Recovered"
      assert_field "user_last_name", with: "Member"
      assert_field "user_email", with: "recovered.member@example.test"
      assert_checked_field "user_role_ids_#{roles(:admin).id}"
      assert_unchecked_field "user_role_ids_#{roles(:user).id}"
      assert_field "user_password", with: ""
      assert_field "user_password_confirmation", with: ""

      fill_in "user_password", with: "replacement-member-password"
      fill_in "user_password_confirmation", with: "replacement-member-password"
      click_button "Submit"
      assert_text "User was successfully updated."
      saved = User.find(member.id)
      assert_current_path edit_admin_user_path(saved)
      assert_equal [ "Recovered", "Member", "recovered.member@example.test" ], saved.attributes.values_at("first_name", "last_name", "email")
      assert_equal [ roles(:admin).id ], saved.roles.ids
      assert saved.valid_password?("replacement-member-password")
      assert_not saved.valid_password?("original-member-password")

      visit edit_admin_user_path(saved)

      assert_field "user_first_name", with: "Recovered"
      assert_field "user_last_name", with: "Member"
      assert_field "user_email", with: saved.email
      assert_checked_field "user_role_ids_#{roles(:admin).id}"
      assert_unchecked_field "user_role_ids_#{roles(:user).id}"
    end

    test "account correction changes credentials atomically and the new password works at login" do
      admin = users(:sean_eshbaugh)
      admin.update!(password: "original-account-password")
      visit edit_admin_account_path
      original_attributes = admin.reload.attributes.slice(*User.column_names)
      original_roles = admin.roles.order(:id).ids

      fill_in "account_first_name", with: "Recovered"
      fill_in "account_last_name", with: "Account"
      fill_in "account_email", with: "recovered.account@example.test"
      fill_in "account_password", with: "replacement-account-password"
      fill_in "account_password_confirmation", with: "mismatched-account-password"
      click_button "Submit"

      assert_text "Confirm Password doesn't match Password"
      assert_equal original_attributes, admin.reload.attributes.slice(*User.column_names)
      assert_equal original_roles, admin.roles.order(:id).ids
      assert admin.valid_password?("original-account-password")
      assert_not admin.valid_password?("replacement-account-password")
      assert_field "account_first_name", with: "Recovered"
      assert_field "account_last_name", with: "Account"
      assert_field "account_email", with: "recovered.account@example.test"
      assert_field "account_password", with: ""
      assert_field "account_password_confirmation", with: ""
      assert_no_selector "input[name='account[role_ids][]']"

      fill_in "account_password", with: "replacement-account-password"
      fill_in "account_password_confirmation", with: "replacement-account-password"
      click_button "Submit"
      assert_text "Your account was successfully updated."
      assert_current_path edit_admin_account_path
      saved = User.find(admin.id)
      assert_equal [ "Recovered", "Account", "recovered.account@example.test" ], saved.attributes.values_at("first_name", "last_name", "email")
      assert_equal original_roles, saved.roles.order(:id).ids

      visit edit_admin_account_path
      assert_field "account_first_name", with: "Recovered"
      assert_field "account_last_name", with: "Account"
      assert_field "account_email", with: saved.email
      assert_field "account_password", with: ""
      assert_field "account_password_confirmation", with: ""

      click_link "Logout"
      assert_current_path root_path
      visit new_user_session_path
      fill_in "Email", with: saved.email
      fill_in "Password", with: "original-account-password"
      find("input[type=submit]").click
      assert_text "Invalid email or password."

      fill_in "Email", with: saved.email
      fill_in "Password", with: "replacement-account-password"
      find("input[type=submit]").click
      assert_current_path root_path
      assert_link "Logout"
      visit edit_admin_account_path
      assert_field "account_email", with: saved.email
      assert_field "account_first_name", with: "Recovered"
    end

    test "create user assign roles edit without changing password and delete" do
      visit new_admin_user_path

      fill_in "First Name", with: "Browser"
      fill_in "Last Name", with: "User"
      fill_in "Email", with: "  BROWSER-USER@EXAMPLE.TEST  "
      fill_in "Password", with: "browser-user-password", exact: true
      fill_in "Confirm Password", with: "browser-user-password"

      find("label[for='user_role_ids_#{roles(:admin).id}'] span").click

      click_button "Submit"

      saved = User.find_by!(email: "browser-user@example.test")

      assert_current_path admin_user_path(saved)
      assert saved.has_role?(:admin)

      password = saved.encrypted_password

      visit edit_admin_user_path(saved)

      fill_in "Last Name", with: "Updated"

      find("label[for='user_role_ids_#{roles(:admin).id}'] span").click
      find("label[for='user_role_ids_#{roles(:user).id}'] span").click

      click_button "Submit"

      assert_current_path edit_admin_user_path(saved.reload)
      assert_equal "Updated", saved.reload.last_name
      assert_equal password, saved.encrypted_password
      assert saved.has_role?(:user)
      assert_not saved.has_role?(:admin)

      visit admin_user_path(saved)

      accept_confirm { click_link "Delete" }

      assert_current_path admin_users_path
      assert_not User.exists?(saved.id)
    end

    test "account changes preserve a blank password" do
      admin = users(:sean_eshbaugh)
      password = admin.encrypted_password

      visit edit_admin_account_path

      fill_in "First Name", with: "Updated"

      click_button "Submit"

      assert_current_path edit_admin_account_path
      assert_equal "Updated", admin.reload.first_name
      assert_equal password, admin.encrypted_password
    end

    test "one name search matches either first or last name" do
      %w[Sean Eshbaugh].each do |name|
        visit admin_users_path

        fill_in "q_first_name_or_last_name_cont", with: name

        click_button "Search"

        assert_selector "tr.user", count: 1
        assert_link "Sean Eshbaugh"
      end
    end

    private

    def displayed_user_paths
      # Read one DOM snapshot rather than separate href reads across Turbo renders.
      page.evaluate_script(<<~JS)
        Array.from(document.querySelectorAll("td.user-name a"), link => new URL(link.href).pathname)
      JS
    end

    def assert_user_paging_filters
      assert_field "q_first_name_or_last_name_cont", with: "Paging"
      assert_field "q_email_cont", with: "role-paging-"
      assert_select "q_roles_name_eq", selected: "User"

      query = Rack::Utils.parse_nested_query(URI.parse(page.current_url).query)

      assert_equal "role_name asc", query.dig("q", "s")
    end
  end
end
