# frozen_string_literal: true

class EnforceGalleryMembershipPolicy < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :pages, '"order" >= 0', name: "pages_order_non_negative"
    add_check_constraint :galleries, '"order" >= 0', name: "galleries_order_non_negative"
    add_check_constraint :gallery_pictures, '"order" >= 0', name: "gallery_pictures_order_non_negative"
    add_index :gallery_pictures, [ :gallery_id, :picture_id ], unique: true
    add_index :gallery_pictures, :gallery_id, unique: true, where: "featured", name: "index_gallery_pictures_on_featured_gallery"
    remove_index :gallery_pictures, :gallery_id, name: "index_gallery_pictures_on_gallery_id"
  end
end
