# frozen_string_literal: true

class GalleryPicture < ApplicationRecord
  scope :by_order, -> { order(:order) }
  scope :featured, -> { where(featured: true) }
  scope :published, -> { where(visible: true) }

  belongs_to :gallery, inverse_of: :gallery_pictures
  belongs_to :picture, inverse_of: :gallery_pictures

  validates :order, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :featured, inclusion: { in: [ true, false ] }
  validates :visible, inclusion: { in: [ true, false ] }
  validate :membership_is_unique

  before_validation :lock_gallery

  private

  def lock_gallery
    Gallery.where(id: gallery_id).lock.pick(:id) if gallery_id
  end

  def membership_is_unique
    return unless gallery

    # Nested edits can remove or change saved rows and add unsaved rows. Replace
    # those rows in the database view with their final submitted state. Unedited
    # cached siblings must not conceal changes committed by another editor.
    pending = gallery.association(:gallery_pictures).target.select do |membership|
      membership.new_record? || membership.changed? || membership.marked_for_destruction?
    end.reject { |membership| membership.equal?(self) || (id && membership.id == id) }
    replaced_ids = pending.filter_map(&:id) + [ id ].compact
    existing = self.class.where(gallery_id: gallery_id).where.not(id: replaced_ids)
    pending = pending.reject(&:marked_for_destruction?)

    if picture_id && (pending.any? { |membership| membership.picture_id == picture_id } || existing.exists?(picture_id: picture_id))
      errors.add(:picture, "has already been added to this gallery")
    end

    if featured? && (pending.any?(&:featured?) || existing.exists?(featured: true))
      errors.add(:featured, "has already been selected for this gallery")
    end
  end
end
