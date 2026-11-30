# frozen_string_literal: true

class Post < ApplicationRecord
  include FriendlyId
  include NameNormalization
  include SlugNormalization
  include OptionalTextNormalization

  MAX_CONTENT_LENGTH = 1_048_576

  scope :alphabetical, -> { order(:title) }
  scope :published, -> { where(visible: true) }
  scope :reverse_alphabetical, -> { order(title: :desc) }
  scope :unpublished, -> { where(visible: false) }

  belongs_to :user

  validates :title, presence: true, length: { maximum: 255 }, uniqueness: { case_sensitive: false }
  validates :body, presence: true, length: { maximum: MAX_CONTENT_LENGTH }, html: { allow_blank: true }
  validates :style, length: { maximum: MAX_CONTENT_LENGTH }, css: { allow_blank: true }
  validates :script, length: { maximum: MAX_CONTENT_LENGTH }, javascript: { allow_blank: true }
  validates :meta_description, length: { maximum: 65535 }
  validates :meta_keywords, length: { maximum: 65535 }
  validates :visible, inclusion: { in: [ true, false ] }

  acts_as_taggable

  # Match tag_list's unowned tags without its per-record query through base_tags.
  has_many :unowned_tags, -> { where(taggings: { tagger_id: nil }) }, through: :tag_taggings, source: :tag

  friendly_id :title

  has_paper_trail

  resourcify

  normalizes_names :title
  normalizes_optional_text :style, :script, :meta_description, :meta_keywords

  def self.ransackable_associations(auth_object = nil)
    %w[user]
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[title body style created_at]
  end

  def published?
    visible
  end
end
