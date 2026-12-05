# frozen_string_literal: true

require "test_helper"
require_relative "../support/syntax_validator_test_helpers"

class JavascriptValidatorTest < ActiveSupport::TestCase
  include SyntaxValidatorTestHelpers

  class DummyClass
    include ActiveModel::Model
    include ActiveModel::Validations

    attr_accessor :script

    validates :script, javascript: true
  end

  test "valid JavaScript" do
    dummy_object = DummyClass.new

    dummy_object.script = 'console.log("test");'

    assert dummy_object.valid?
  end

  test "invalid JavaScript on first line" do
    dummy_object = DummyClass.new

    dummy_object.script = "function(x, y, { return x + y; }"

    assert_not dummy_object.valid?

    assert_match(/SyntaxError: .* at line 1/, dummy_object.errors[:script].first)
    assert_includes dummy_object.errors[:script].first, dummy_object.script
  end

  test "invalid JavaScript on second line" do
    dummy_object = DummyClass.new

    dummy_object.script = "console.log(\"test\");\nfunction(x, y, { return x + y; }"

    assert_not dummy_object.valid?

    assert_match(/SyntaxError: .* at line 2/, dummy_object.errors[:script].first)
    assert_includes dummy_object.errors[:script].first, "function(x, y, { return x + y; }"
  end

  test "crashes and unfamiliar failure output are not author errors" do
    [ checker_result(exitstatus: nil), checker_result(exitstatus: 2, stderr: "fatal checker error"),
      checker_result(exitstatus: 1, stderr: "Cannot find source file") ].each do |result|
      SyntaxValidatorProcess.stub(:run, result) do
        assert_checker_unavailable DummyClass.new(script: "window.test = true;"), :script
      end
    end
  end

  test "temporary source is safely passed as an argument and removed when the checker fails" do
    path = nil
    check = lambda do |*command|
      assert_equal [ "node", "--check" ], command.first(2)

      path = command.last

      assert_equal "window.test = true;", File.read(path)

      raise SyntaxValidatorProcess::Failure, "executable unavailable"
    end

    SyntaxValidatorProcess.stub(:run, check) do
      assert_checker_unavailable DummyClass.new(script: "window.test = true;"), :script
    end

    assert_not File.exist?(path)
  end

  test "warnings on a successful check are not syntax errors and source is never executed" do
    SyntaxValidatorProcess.stub(:run, checker_result(stderr: "a Node warning")) do
      assert DummyClass.new(script: "window.test = true;").valid?
    end

    assert DummyClass.new(script: "throw new Error('must not run'); const x = globalThis?.missing ?? (() => 1); class Example { #value = x; }").valid?
    assert_not DummyClass.new(script: "export const x = 1;").valid?
  end
end
