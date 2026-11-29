# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_11_29_204109) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.bigint "byte_size", null: false
    t.string "checksum", null: false
    t.datetime "created_at", precision: nil, null: false
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "friendly_id_slugs", force: :cascade do |t|
    t.string "slug", null: false
    t.integer "sluggable_id", null: false
    t.string "sluggable_type", limit: 50
    t.string "scope"
    t.datetime "created_at", precision: nil
    t.index ["slug", "sluggable_type", "scope"], name: "index_friendly_id_slugs_on_slug_and_sluggable_type_and_scope", unique: true
    t.index ["slug", "sluggable_type"], name: "index_friendly_id_slugs_on_slug_and_sluggable_type"
    t.index ["sluggable_id"], name: "index_friendly_id_slugs_on_sluggable_id"
    t.index ["sluggable_type"], name: "index_friendly_id_slugs_on_sluggable_type"
  end

  create_table "galleries", force: :cascade do |t|
    t.string "name", default: "", null: false
    t.string "slug", null: false
    t.text "description", default: "", null: false
    t.integer "order", default: 0, null: false
    t.boolean "visible", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_galleries_on_lower_name", unique: true
    t.index ["slug"], name: "index_galleries_on_slug", unique: true
    t.check_constraint "\"order\" >= 0", name: "galleries_order_non_negative"
    t.check_constraint "name::text ~ '[^[:space:]]'::text", name: "galleries_name_not_blank"
    t.check_constraint "slug::text ~ '[^[:space:]]'::text", name: "galleries_slug_not_blank"
  end

  create_table "gallery_pictures", force: :cascade do |t|
    t.integer "gallery_id", null: false
    t.integer "picture_id", null: false
    t.integer "order", default: 0, null: false
    t.boolean "visible", default: true, null: false
    t.boolean "featured", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["gallery_id", "picture_id"], name: "index_gallery_pictures_on_gallery_id_and_picture_id", unique: true
    t.index ["gallery_id"], name: "index_gallery_pictures_on_featured_gallery", unique: true, where: "featured"
    t.index ["picture_id"], name: "index_gallery_pictures_on_picture_id"
    t.check_constraint "\"order\" >= 0", name: "gallery_pictures_order_non_negative"
  end

  create_table "links", force: :cascade do |t|
    t.text "text", default: "", null: false
    t.text "url", default: "", null: false
    t.text "description", default: "", null: false
    t.datetime "published_at", precision: nil, null: false
    t.boolean "visible", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["published_at"], name: "index_links_on_published_at"
  end

  create_table "pages", force: :cascade do |t|
    t.string "title", default: "", null: false
    t.string "slug", null: false
    t.text "body", default: "", null: false
    t.text "style", default: "", null: false
    t.text "script", default: "", null: false
    t.text "meta_description", default: "", null: false
    t.text "meta_keywords", default: "", null: false
    t.integer "order", default: 0, null: false
    t.string "color", default: "#000000", null: false
    t.boolean "show_in_menu", default: true, null: false
    t.boolean "visible", default: true, null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index "lower((title)::text)", name: "index_pages_on_lower_title", unique: true
    t.index ["slug"], name: "index_pages_on_slug", unique: true
    t.check_constraint "\"order\" >= 0", name: "pages_order_non_negative"
    t.check_constraint "slug::text ~ '[^[:space:]]'::text", name: "pages_slug_not_blank"
    t.check_constraint "title::text ~ '[^[:space:]]'::text", name: "pages_title_not_blank"
  end

  create_table "pictures", force: :cascade do |t|
    t.text "title", default: "", null: false
    t.text "alt_text", default: "", null: false
    t.text "caption", default: "", null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "slug", null: false
    t.index ["slug"], name: "index_pictures_on_slug", unique: true
    t.check_constraint "slug::text ~ '[^[:space:]]'::text", name: "pictures_slug_not_blank"
    t.check_constraint "title ~ '[^[:space:]]'::text", name: "pictures_title_not_blank"
  end

  create_table "posts", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "title", default: "", null: false
    t.string "slug", null: false
    t.text "body", default: "", null: false
    t.text "style", default: "", null: false
    t.text "script", default: "", null: false
    t.text "meta_description", default: "", null: false
    t.text "meta_keywords", default: "", null: false
    t.boolean "visible", default: true, null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index "lower((title)::text)", name: "index_posts_on_lower_title", unique: true
    t.index ["slug"], name: "index_posts_on_slug", unique: true
    t.index ["user_id"], name: "index_posts_on_user_id"
    t.check_constraint "slug::text ~ '[^[:space:]]'::text", name: "posts_slug_not_blank"
    t.check_constraint "title::text ~ '[^[:space:]]'::text", name: "posts_title_not_blank"
  end

  create_table "roles", force: :cascade do |t|
    t.string "name", null: false
    t.string "resource_type"
    t.bigint "resource_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["name", "resource_type", "resource_id"], name: "index_roles_on_name_and_resource_type_and_resource_id", unique: true, nulls_not_distinct: true
    t.index ["resource_type", "resource_id"], name: "index_roles_on_resource_type_and_resource_id"
    t.check_constraint "name::text ~ '[^[:space:]]'::text", name: "roles_name_not_blank"
    t.check_constraint "resource_id IS NULL OR resource_type IS NOT NULL", name: "roles_resource_type_required"
  end

  create_table "taggings", force: :cascade do |t|
    t.integer "tag_id"
    t.integer "taggable_id"
    t.string "taggable_type"
    t.integer "tagger_id"
    t.string "tagger_type"
    t.string "context", limit: 128
    t.datetime "created_at", precision: nil
    t.index ["context"], name: "index_taggings_on_context"
    t.index ["tag_id", "taggable_id", "taggable_type", "context", "tagger_id", "tagger_type"], name: "taggings_idx", unique: true
    t.index ["tag_id"], name: "index_taggings_on_tag_id"
    t.index ["taggable_id", "taggable_type", "context"], name: "index_taggings_on_taggable_id_and_taggable_type_and_context"
    t.index ["taggable_id", "taggable_type", "tagger_id", "context"], name: "taggings_idy"
    t.index ["taggable_id"], name: "index_taggings_on_taggable_id"
    t.index ["taggable_type"], name: "index_taggings_on_taggable_type"
    t.index ["tagger_id", "tagger_type"], name: "index_taggings_on_tagger_id_and_tagger_type"
    t.index ["tagger_id"], name: "index_taggings_on_tagger_id"
  end

  create_table "tags", force: :cascade do |t|
    t.string "name"
    t.integer "taggings_count", default: 0
    t.index ["name"], name: "index_tags_on_name", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "first_name", default: "", null: false
    t.string "last_name", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at", precision: nil
    t.datetime "remember_created_at", precision: nil
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "slug", null: false
    t.index "lower((email)::text)", name: "index_users_on_lower_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["slug"], name: "index_users_on_slug", unique: true
    t.check_constraint "first_name::text ~ '[^[:space:]]'::text", name: "users_first_name_not_blank"
    t.check_constraint "last_name::text ~ '[^[:space:]]'::text", name: "users_last_name_not_blank"
    t.check_constraint "slug::text ~ '[^[:space:]]'::text", name: "users_slug_not_blank"
  end

  create_table "users_roles", id: false, force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "role_id", null: false
    t.index ["role_id"], name: "index_users_roles_on_role_id"
    t.index ["user_id", "role_id"], name: "index_users_roles_on_user_id_and_role_id", unique: true
  end

  create_table "versions", force: :cascade do |t|
    t.string "item_type", null: false
    t.integer "item_id", null: false
    t.string "event", null: false
    t.string "whodunnit"
    t.text "object"
    t.datetime "created_at", precision: nil
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "gallery_pictures", "galleries"
  add_foreign_key "gallery_pictures", "pictures"
  add_foreign_key "posts", "users"
  add_foreign_key "taggings", "tags"
  add_foreign_key "users_roles", "roles"
  add_foreign_key "users_roles", "users"
end
