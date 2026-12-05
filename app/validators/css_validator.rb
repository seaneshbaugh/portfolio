# frozen_string_literal: true

class CssValidator < ActiveModel::EachValidator
  PARSER = Rails.root.join("lib/validators/css.cjs").freeze

  def validate_each(record, attribute, value)
    result = SyntaxValidatorProcess.run("node", PARSER.to_s, stdin_data: value)

    raise SyntaxValidatorProcess::Failure, "checker exited unsuccessfully (#{result.status}): #{result.stderr}" unless result.status.success?

    errors = JSON.parse(result.stdout)

    unless errors.is_a?(Array) && errors.all? { |error| error.is_a?(String) }
      raise SyntaxValidatorProcess::Failure, "checker returned an invalid response"
    end

    errors.each { |error| record.errors.add(attribute, error) }
  rescue JSON::ParserError => error
    SyntaxValidatorProcess.unavailable(record, attribute, "CSS", error)
  rescue SyntaxValidatorProcess::Failure => error
    SyntaxValidatorProcess.unavailable(record, attribute, "CSS", error)
  end
end
