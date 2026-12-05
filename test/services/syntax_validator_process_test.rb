# frozen_string_literal: true

require "test_helper"
require "rbconfig"

class SyntaxValidatorProcessTest < ActiveSupport::TestCase
  test "arguments and stdin are literal while both output streams are drained" do
    literal = "a path with spaces; $(not-a-command)"
    result = SyntaxValidatorProcess.run(RbConfig.ruby, "-e", 'STDERR.write("warning"); STDOUT.write(ARGV.first + STDIN.read)', literal, stdin_data: " source")

    assert result.status.success?
    assert_equal literal + " source", result.stdout
    assert_equal "warning", result.stderr
  end

  test "a missing executable is an explicit process failure" do
    assert_raises(SyntaxValidatorProcess::Failure) { SyntaxValidatorProcess.run("/missing-portfolio-syntax-checker") }
  end

  test "output collection is bounded and the child is reaped" do
    Dir.mktmpdir do |directory|
      pidfile = File.join(directory, "pid")
      error = assert_raises(SyntaxValidatorProcess::Failure) do
        SyntaxValidatorProcess.run(RbConfig.ruby, "-e", 'File.write(ARGV.first, Process.pid); loop { STDOUT.write("x" * 8192) }', pidfile)
      end

      assert_match(/output exceeded/, error.message)
      assert_raises(Errno::ECHILD) { Process.waitpid(Integer(File.read(pidfile)), Process::WNOHANG) }
    end
  end

  test "the deadline covers inherited pipes and kills descendants even after the parent exits" do
    Dir.mktmpdir do |directory|
      childfile = File.join(directory, "child")
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      error = assert_raises(SyntaxValidatorProcess::Failure) do
        SyntaxValidatorProcess.run(RbConfig.ruby, "-rrbconfig", "-e", 'pid = Process.spawn(RbConfig.ruby, "-e", "sleep 30"); File.write(ARGV.first, pid)', childfile, timeout: 0.5)
      end

      assert_match(/exceeded/, error.message)
      assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 3

      child = Integer(File.read(childfile))
      # A killed, reparented child may briefly remain a zombie until PID 1 reaps
      # it. Neither a zombie nor an absent process can retain our pipes or run.
      stat = File.read("/proc/#{child}/stat") if File.exist?("/proc/#{child}/stat")

      assert stat.nil? || stat.split[2] == "Z", "Checker descendant is still running"
    end
  end
end
