# frozen_string_literal: true

require "minitest/mock"

module SyntaxValidatorTestHelpers
  def checker_result(stdout: "", stderr: "", exitstatus: 0)
    status = Object.new
    status.define_singleton_method(:success?) { exitstatus == 0 }
    status.define_singleton_method(:exitstatus) { exitstatus }

    SyntaxValidatorProcess::Result.new(stdout, stderr, status)
  end

  def assert_checker_unavailable(object, attribute)
    assert_not object.valid?
    assert_equal [ :syntax_checker_unavailable ], object.errors.details.fetch(attribute).pluck(:error)
  end
end
