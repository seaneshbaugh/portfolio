# frozen_string_literal: true

require "test_helper"
require_relative "../support/syntax_validator_test_helpers"

class CssColorValidatorTest < ActiveSupport::TestCase
  include SyntaxValidatorTestHelpers

  class DummyClass
    include ActiveModel::Model
    include ActiveModel::Validations

    attr_accessor :color

    validates :color, css_color: true
  end

  class OptionalDummyClass < DummyClass
    clear_validators!

    validates :color, css_color: { allow_blank: true }
  end

  test "nil blank and non-string values produce validation errors" do
    [ nil, "", " ", 123, false, [], {} ].each do |color|
      object = DummyClass.new(color: color)

      assert_not object.valid?, "Expected #{color.inspect} to be invalid"
      assert_equal [ "is invalid" ], object.errors[:color]
    end
  end

  test "a valid line inside an invalid string does not match" do
    [ "#abcdef\n", "invalid\n#abcdef", "#abcdef\ninvalid", "#abc\n#def" ].each do |color|
      object = DummyClass.new(color: color)

      assert_not object.valid?, "Expected #{color.inspect} to be invalid"
      assert_equal [ "is invalid" ], object.errors[:color]
    end
  end

  test "supported hex and functional color formats remain valid" do
    [ "#abc", "#ABCD", "#abcdef", "#abcdef12", "rgb(255, 0, 0)", "rgba(255, 0, 0, 0.5)", "hsl(120, 50%, 50%)", "hsla(120, 50%, 50%, 0.5)" ].each do |color|
      assert DummyClass.new(color: color).valid?, "Expected #{color.inspect} to be valid"
    end
  end

  test "named colors special keywords and modern color functions are supported" do
    colors = %w[
      aliceblue antiquewhite aqua aquamarine azure beige bisque black blanchedalmond blue
      blueviolet brown burlywood cadetblue chartreuse chocolate coral cornflowerblue cornsilk crimson
      cyan darkblue darkcyan darkgoldenrod darkgray darkgreen darkgrey darkkhaki darkmagenta
      darkolivegreen darkorange darkorchid darkred darksalmon darkseagreen darkslateblue darkslategray
      darkslategrey darkturquoise darkviolet deeppink deepskyblue dimgray dimgrey dodgerblue firebrick
      floralwhite forestgreen fuchsia gainsboro ghostwhite gold goldenrod gray green greenyellow grey
      honeydew hotpink indianred indigo ivory khaki lavender lavenderblush lawngreen lemonchiffon
      lightblue lightcoral lightcyan lightgoldenrodyellow lightgray lightgreen lightgrey lightpink
      lightsalmon lightseagreen lightskyblue lightslategray lightslategrey lightsteelblue lightyellow
      lime limegreen linen magenta maroon mediumaquamarine mediumblue mediumorchid mediumpurple
      mediumseagreen mediumslateblue mediumspringgreen mediumturquoise mediumvioletred midnightblue
      mintcream mistyrose moccasin navajowhite navy oldlace olive olivedrab orange orangered orchid
      palegoldenrod palegreen paleturquoise palevioletred papayawhip peachpuff peru pink plum
      powderblue purple rebeccapurple red rosybrown royalblue saddlebrown salmon sandybrown
      seagreen seashell sienna silver skyblue slateblue slategray slategrey snow springgreen
      steelblue tan teal thistle tomato turquoise violet wheat white whitesmoke yellow yellowgreen
    ]

    assert_equal 148, colors.length

    colors += %w[transparent currentColor Canvas CanvasText AccentColor AccentColorText
      LinkText VisitedText ActiveText ButtonFace ButtonText ButtonBorder Field FieldText
      GrayText Highlight HighlightText SelectedItem SelectedItemText Mark MarkText
      inherit initial unset revert revert-layer]
    colors += [ "ReBeCcApUrPlE", "rgb(255 0 0 / 50%)", "hsl(120deg 50% 50%)",
      "hwb(120 10% 20%)", "lab(50% 20 30)", "lch(50% 30 120)",
      "oklab(60% 0.1 0.1)", "oklch(60% 0.2 30)", "color(display-p3 1 0 0)",
      "color-mix(in oklab, red 25%, blue)", "rgb(from red r g b / 50%)",
      "light-dark(white, black)", "var(--page-color)", "var(--page-color, teal)",
      "var(--page-color, var(--fallback, red))", "rgb(var(--channels) / 50%)" ]

    colors.each do |color|
      assert DummyClass.new(color: color).valid?, "Expected #{color.inspect} to be valid"
    end
  end

  test "malformed values incomplete functions and extra declarations are rejected" do
    [ "unknowncolor", "#12345", "rgb(nope)", "rgb(1 2 3", "rgb(1 2 3))",
      "var(--color", "var(color)", "var(--color red)", "var(--color) red",
      "red blue", "rgb(1 2 3) garbage", "red !important", "red; background: black",
      "var(--color, red; background: black)", "var(--color, red !important)", "url(https://example.com)",
      "red/*", "var(--color, {red})" ].each do |color|
      assert_not DummyClass.new(color: color).valid?, "Expected #{color.inspect} to be invalid"
    end
  end

  test "variable colors defer substituted value validity to the browser" do
    # A channel list or a nested fallback can only be type checked after CSS
    # custom properties are resolved in the element's cascade.
    assert DummyClass.new(color: "rgb(var(--channels))").valid?
    assert DummyClass.new(color: "var(--color,)").valid?
  end

  test "allow_blank continues to accept absent optional colors" do
    [ nil, "", " " ].each do |color|
      assert OptionalDummyClass.new(color: color).valid?
    end

    assert_not OptionalDummyClass.new(color: "invalid").valid?
  end

  test "valid RGB hex" do
    dummy_object = DummyClass.new

    dummy_object.color = "#abcdef"

    assert dummy_object.valid?
  end

  test "invalid RGB hex" do
    dummy_object = DummyClass.new

    dummy_object.color = "#1234567"

    assert_not dummy_object.valid?

    assert_equal([ "is invalid" ], dummy_object.errors[:color])
  end

  test "checker failures are distinct from invalid colors and are not cached" do
    color = "#012abc"

    CssColorValidator::CACHE.delete(color)

    object = DummyClass.new(color: color)

    [ checker_result(exitstatus: 1, stderr: "Cannot find parser dependency"),
      checker_result(exitstatus: nil), checker_result(stdout: "unexpected") ].each do |result|
      SyntaxValidatorProcess.stub(:run, result) { assert_checker_unavailable object, :color }
    end

    SyntaxValidatorProcess.stub(:run, ->(*) { raise SyntaxValidatorProcess::Failure, "checker exceeded deadline" }) do
      assert_checker_unavailable object, :color
    end

    assert object.valid?, "A transient checker outage must be retried rather than cached as an invalid color"
  ensure
    CssColorValidator::CACHE.delete(color)
  end
end
