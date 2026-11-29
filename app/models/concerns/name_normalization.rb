# frozen_string_literal: true

module NameNormalization
  extend ActiveSupport::Concern

  class_methods do
    def normalizes_names(*attributes)
      normalizes(*attributes, with: ->(value) { value.strip })
    end
  end
end
