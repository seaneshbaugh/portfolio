# frozen_string_literal: true

module OptionalTextNormalization
  extend ActiveSupport::Concern

  class_methods do
    def normalizes_optional_text(*attributes)
      normalizes(*attributes, with: ->(value) { value.nil? ? String.new : value }, apply_to_nil: true)
    end
  end
end
