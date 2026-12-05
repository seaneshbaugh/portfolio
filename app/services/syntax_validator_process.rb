# frozen_string_literal: true

require "open3"
require "timeout"

# Run syntax checkers without a shell. Bound both execution and pipe collection;
# killing the process group also closes pipes inherited by any descendants.
class SyntaxValidatorProcess
  class Failure < StandardError; end

  TIMEOUT = 5
  OUTPUT_LIMIT = 64 * 1024
  Result = Data.define(:stdout, :stderr, :status)

  def self.run(*command, stdin_data: "", timeout: TIMEOUT)
    Open3.popen3(*command, pgroup: true) do |stdin, stdout, stderr, waiter|
      workers = []

      begin
        Timeout.timeout(timeout) do
          writer = worker(workers) do
            begin
              stdin.write(stdin_data)
            rescue Errno::EPIPE
              # The checker can exit before consuming all input. Its exit status
              # and output still determine whether that was a syntax failure.
            ensure
              stdin.close
            end
          end

          output = worker(workers) { read_output(stdout) }
          errors = worker(workers) { read_output(stderr) }
          result = Result.new(output.value, errors.value, waiter.value)

          writer.value

          result
        end
      ensure
        begin
          Process.kill("KILL", -waiter.pid)
        rescue Errno::ESRCH
          # The complete process group has already exited.
        end

        [ stdin, stdout, stderr ].each { |pipe| pipe.close unless pipe.closed? }

        workers.each do |thread|
          begin
            thread.join
          rescue StandardError
            # Preserve the original failure from Thread#value above.
          end
        end
      end
    end
  rescue Timeout::Error
    raise Failure, "checker exceeded #{timeout} seconds"
  rescue SystemCallError, IOError => error
    raise Failure, "checker process failed: #{error.message}"
  end

  def self.unavailable(record, attribute, checker, error)
    Rails.logger.error("#{checker} validation unavailable: #{error.message}")

    record.errors.add(attribute, :syntax_checker_unavailable)
  end

  def self.worker(workers, &block)
    Thread.new(&block).tap do |thread|
      thread.report_on_exception = false

      workers << thread
    end
  end
  private_class_method :worker

  def self.read_output(pipe)
    output = +""

    loop do
      output << pipe.readpartial(4096)

      raise Failure, "checker output exceeded #{OUTPUT_LIMIT} bytes" if output.bytesize > OUTPUT_LIMIT
    end
  rescue EOFError
    output
  end
  private_class_method :read_output
end
