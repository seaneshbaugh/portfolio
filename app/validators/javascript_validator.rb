# frozen_string_literal: true

class JavascriptValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    Tempfile.create([ "script-validation", ".cjs" ]) do |script|
      script.write(value)
      script.flush

      result = SyntaxValidatorProcess.run("node", "--check", script.path)

      return if result.status.success?

      # Only a normal syntax-check exit with a diagnostic for our source file is
      # an author error. Crashes, missing files and unfamiliar output are outages.
      diagnostic = result.stderr.match(/\A#{Regexp.escape(script.path)}:(\d+)\r?\n(.*?)\n(SyntaxError: [^\r\n]+)/m)

      unless result.status.exitstatus == 1 && diagnostic
        raise SyntaxValidatorProcess::Failure, "checker exited unsuccessfully (#{result.status}): #{result.stderr}"
      end

      record.errors.add(attribute, "#{diagnostic[3]} at line #{diagnostic[1]}\n #{diagnostic[2].rstrip}")
    end
  rescue SyntaxValidatorProcess::Failure => error
    SyntaxValidatorProcess.unavailable(record, attribute, "JavaScript", error)
  end
end
