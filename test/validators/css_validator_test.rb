# frozen_string_literal: true

require "test_helper"
require_relative "../support/syntax_validator_test_helpers"

class CssValidatorTest < ActiveSupport::TestCase
  include SyntaxValidatorTestHelpers

  class DummyClass
    include ActiveModel::Model
    include ActiveModel::Validations

    attr_accessor :style

    validates :style, css: true
  end

  test "valid CSS" do
    dummy_object = DummyClass.new

    dummy_object.style = "h1 { color: #fe12bc; }"

    assert dummy_object.valid?
  end

  test "invalid CSS" do
    dummy_object = DummyClass.new

    dummy_object.style = "h1 color: #fe12bc; }"

    assert_not dummy_object.valid?

    assert_equal([ "undefined:1:21: missing '{'" ], dummy_object.errors[:style])
  end

  test "CSS containing quotes is parsed as source text" do
    dummy_object = DummyClass.new(style: %q(.caption::before { content: "it's a picture"; }))

    assert dummy_object.valid?
  end

  test "checker failures and malformed responses are not author syntax errors" do
    [ checker_result(exitstatus: 1, stderr: "Cannot find module css"),
      checker_result(exitstatus: nil), checker_result(stdout: "not JSON"),
      checker_result(stdout: "{}"), checker_result(stdout: "[123]") ].each do |result|
      SyntaxValidatorProcess.stub(:run, result) do
        assert_checker_unavailable DummyClass.new(style: "p { color: red; }"), :style
      end
    end

    SyntaxValidatorProcess.stub(:run, ->(*) { raise SyntaxValidatorProcess::Failure, "checker exceeded deadline" }) do
      assert_checker_unavailable DummyClass.new(style: "p { color: red; }"), :style
    end
  end

  test "successful checks ignore stderr warnings and accept representative modern values" do
    SyntaxValidatorProcess.stub(:run, checker_result(stdout: "[]", stderr: "a Node warning")) do
      assert DummyClass.new(style: "p { color: red; }").valid?
    end

    assert DummyClass.new(style: ":root { --accent: oklch(60% 0.2 30); } @media (width > 40rem) { p { color: var(--accent); } }").valid?
  end
end
