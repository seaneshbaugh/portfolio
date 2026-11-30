# frozen_string_literal: true

class Page < ApplicationRecord
  extend FriendlyId
  include NameNormalization
  include SlugNormalization
  include OptionalTextNormalization

  MAX_CONTENT_LENGTH = 1_048_576

  scope :alphabetical, -> { order(:title) }
  scope :by_order, -> { order(:order) }
  scope :in_menu, -> { where(show_in_menu: true) }
  scope :published, -> { where(visible: true) }
  scope :reverse_alphabetical, -> { order(title: :desc) }

  validates :title, presence: true, length: { maximum: 255 }, uniqueness: { case_sensitive: false }
  validates :body, presence: true, length: { maximum: MAX_CONTENT_LENGTH }, html: { allow_blank: true }
  validates :style, length: { maximum: MAX_CONTENT_LENGTH }, css: { allow_blank: true }
  validates :script, length: { maximum: MAX_CONTENT_LENGTH }, javascript: { allow_blank: true }
  validates :meta_description, length: { maximum: 65535 }
  validates :meta_keywords, length: { maximum: 65535 }
  validates :order, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :color, presence: true, css_color: true
  validates :show_in_menu, inclusion: { in: [ true, false ] }
  validates :visible, inclusion: { in: [ true, false ] }

  friendly_id :title

  has_paper_trail

  resourcify

  normalizes_names :title
  normalizes_optional_text :style, :script, :meta_description, :meta_keywords

  def self.ransackable_associations(auth_object = nil)
    []
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[title body style script order created_at]
  end

  def published?
    visible
  end
end
