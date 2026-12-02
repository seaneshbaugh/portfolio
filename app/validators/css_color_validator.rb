# frozen_string_literal: true

class CssColorValidator < ActiveModel::EachValidator
  PARSER = Rails.root.join("lib/validators/css_color.cjs").freeze
  CACHE = ActiveSupport::Cache::MemoryStore.new(size: 1.megabyte)

  def validate_each(record, attribute, value)
    return if options[:allow_blank] && value.blank?
    return if value.is_a?(String) && value.present? && valid_color?(value)

    record.errors.add(attribute, options[:message] || :invalid)
  end

  private

  def valid_color?(value)
    CACHE.fetch(value) do
      output, stderr, status = Open3.capture3("node", PARSER.to_s, stdin_data: value)

      raise IOError, "CSS color parser failed: #{stderr}" unless status.success?

      output == "true"
    end
  rescue SystemCallError, IOError => error
    Rails.logger.error(error.message)

    false
  end
end
