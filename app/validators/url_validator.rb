# frozen_string_literal: true

class UrlValidator < ActiveModel::EachValidator
  DEFAULT_ALLOWED_SCHEMES = %w[ftp http https mailto].freeze
  RECIPIENT_HEADERS = %w[to cc bcc].freeze
  HEADER_NAME = /\A[A-Za-z][A-Za-z0-9-]*\z/.freeze

  def validate_each(record, attribute, value)
    record.errors.add(attribute, options[:message] || :invalid) unless valid_url?(value)
  end

  private

  def valid_url?(value)
    return false unless value.is_a?(String) && value.valid_encoding? && value.ascii_only?

    uri = URI.parse(value)

    return false unless valid_schemes.include?(uri.scheme)

    case uri
    when URI::MailTo
      valid_mailto?(uri)
    when URI::HTTP, URI::FTP
      uri.host.present? && uri.port.between?(1, 65_535)
    else
      false
    end
  rescue URI::Error, ArgumentError
    false
  end

  def valid_mailto?(uri)
    return false if uri.fragment || uri.headers.any? { |name, value| name.blank? || !value.is_a?(String) }

    # parse alone skips MailTo's component checks; build invokes those checks.
    URI::MailTo.build(to: uri.to, headers: uri.headers)

    recipients = uri.to.empty? ? [] : decoded(uri.to).split(",", -1)

    uri.headers.each do |raw_name, raw_value|
      name = decoded(raw_name)
      value = decoded(raw_value)

      return false unless name.match?(HEADER_NAME) && value.valid_encoding?

      if RECIPIENT_HEADERS.include?(name.downcase)
        return false if value.empty?

        recipients.concat(value.split(",", -1))
      elsif name.downcase != "body" && value.match?(/[\r\n]/)
        return false
      end
    end

    recipients.any? && recipients.all? { |recipient| valid_recipient?(recipient) }
  end

  def valid_recipient?(recipient)
    return false unless recipient.valid_encoding? && URI::MailTo::EMAIL_REGEXP.match?(recipient)

    local_part = recipient.split("@", 2).first

    !local_part.start_with?(".") && !local_part.end_with?(".") && !local_part.include?("..")
  end

  def decoded(value)
    # URI decoding preserves '+' in addresses and subjects; form decoding doesn't.
    URI::DEFAULT_PARSER.unescape(value).force_encoding(Encoding::UTF_8)
  end

  def valid_schemes
    Array(options[:allowed_schemes] || DEFAULT_ALLOWED_SCHEMES).map { |scheme| scheme.to_s.downcase }
  end
end
