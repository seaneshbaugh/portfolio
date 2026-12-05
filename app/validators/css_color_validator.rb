# frozen_string_literal: true

class CssColorValidator < ActiveModel::EachValidator
  PARSER = Rails.root.join("lib/validators/css_color.cjs").freeze
  CACHE = ActiveSupport::Cache::MemoryStore.new(size: 1.megabyte)

  def validate_each(record, attribute, value)
    return if options[:allow_blank] && value.blank?
    return if value.is_a?(String) && value.present? && valid_color?(value)

    record.errors.add(attribute, options[:message] || :invalid)
  rescue SyntaxValidatorProcess::Failure => error
    SyntaxValidatorProcess.unavailable(record, attribute, "CSS color", error)
  end

  private

  def valid_color?(value)
    CACHE.fetch(value) do
      result = SyntaxValidatorProcess.run("node", PARSER.to_s, stdin_data: value)

      unless result.status.success? && %w[true false].include?(result.stdout)
        raise SyntaxValidatorProcess::Failure, "checker failed or returned an invalid response (#{result.status}): #{result.stderr}"
      end

      result.stdout == "true"
    end
  end
end
