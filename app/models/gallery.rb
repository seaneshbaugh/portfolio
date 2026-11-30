# frozen_string_literal: true

class Gallery < ApplicationRecord
  extend FriendlyId
  include NameNormalization
  include SlugNormalization
  include OptionalTextNormalization

  scope :alphabetical, -> { order(:name) }
  scope :by_order, -> { order(:order) }
  scope :published, -> { where(visible: true) }
  scope :reverse_alphabetical, -> { order(name: :desc) }

  has_many :gallery_pictures, inverse_of: :gallery, dependent: :destroy
  has_many :pictures, through: :gallery_pictures, inverse_of: :galleries
  has_one :cover_gallery_picture, -> {
    published.joins(:picture)
      .select("DISTINCT ON (gallery_pictures.gallery_id) gallery_pictures.*")
      .order(:gallery_id, featured: :desc, order: :asc, created_at: :asc, id: :asc)
  }, class_name: "GalleryPicture", inverse_of: :gallery

  accepts_nested_attributes_for :gallery_pictures, allow_destroy: true

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { case_sensitive: false }
  validates :description, length: { maximum: 16_777_215 }, html: { allow_blank: true }
  validates :order, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :visible, inclusion: { in: [ true, false ] }

  before_validation :lock_gallery_for_membership_changes
  before_save :clear_featured_memberships_being_replaced

  friendly_id :name

  has_paper_trail

  resourcify

  normalizes_names :name
  normalizes_optional_text :description

  def self.ransackable_associations(auth_object = nil)
    []
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[name description order created_at]
  end

  def featured_picture
    gallery_pictures.published.featured.by_order.chronological.joins(:picture).first&.picture
  end

  def featured_or_first_picture
    cover_gallery_picture&.picture
  end

  def first_picture
    gallery_pictures.published.by_order.chronological.joins(:picture).first&.picture
  end

  def published?
    visible
  end

  private

  # Lock without reloading this object, which would discard nested form edits.
  def lock_gallery_for_membership_changes
    self.class.where(id: id).lock.pick(:id) if persisted?
  end

  def clear_featured_memberships_being_replaced
    demoted_ids = gallery_pictures.target.select do |membership|
      membership.persisted? && !membership.marked_for_destruction? &&
        membership.will_save_change_to_featured? && !membership.featured?
    end.map(&:id)

    # Leave the in-memory changes dirty: autosave still writes timestamps and
    # runs the ordinary membership callbacks after clearing the unique slot.
    gallery_pictures.where(id: demoted_ids).update_all(featured: false) if demoted_ids.any?
  end
end
