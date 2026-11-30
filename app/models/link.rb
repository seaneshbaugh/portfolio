# frozen_string_literal: true

class Link < ApplicationRecord
  include OptionalTextNormalization

  scope :chronological, -> { order(:published_at) }
  scope :published, -> { where(visible: true) }
  scope :reverse_chronological, -> { order(published_at: :desc) }
  scope :unpublished, -> { where(visible: false) }

  validates :published_at, presence: true
  validates :text, presence: true, length: { maximum: 255 }
  validates :url, presence: true, length: { maximum: 2048 }, url: { allow_blank: true }
  validates :description, length: { maximum: 2047 }
  validates :visible, inclusion: { in: [ true, false ] }

  acts_as_taggable

  has_paper_trail

  resourcify

  normalizes_optional_text :description

  def self.ransackable_associations(auth_object = nil)
    []
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[text url description created_at]
  end

  def published?
    visible
  end
end
