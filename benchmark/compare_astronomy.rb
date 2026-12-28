# frozen_string_literal: true

# ruby benchmark/compare_astronomy.rb /path/to/baseline/lib [lib]
require "rbconfig"
require "benchmark"

if ARGV.first == "--worker"
  ARGV.shift
  require "qreki"
  start = Qreki.ymdt2jd(2026, 1, 1, 0, 0, 0)
  jobs = [
    -> { Qreki.calc(2026, 1, 1) },
    -> { Qreki.calendar(2026) },
    -> { 100.times { |i| Qreki.calc_saku(start + i * 32) } },
    -> { 100.times { |i| Qreki.calc_chu(start + i, 15) } },
    -> { Qreki.moon_phase_times(2026) },
    -> { 100.times { |i| Qreki.moon_illumination(Date.new(2026, 1, 1) + i) } },
    -> { Qreki.explain(Date.new(2033, 12, 22)) }
  ]
  $stdout.sync = true
  $stdin.each_line do
    puts jobs.map { |job| Fiber.new { GC.start; Benchmark.realtime(&job) * 1000 }.resume }.join(",")
  end
  exit
end

def median(values)
  a = values.sort
  (a.fetch(9) + a.fetch(10)) / 2
end

paths = [ARGV.fetch(0), ARGV.fetch(1, "lib")].map { |dir| File.expand_path(dir) }
paths.each { |dir| abort "Missing #{dir}/qreki.rb" unless File.file?(File.join(dir, "qreki.rb")) }
samples = [[], []]
workers = []
begin
  paths.each { |dir| workers << IO.popen([RbConfig.ruby, "-I", dir, __FILE__, "--worker"], "r+") }
  22.times do |round|
    (round.even? ? [0, 1] : [1, 0]).each do |index|
      worker = workers.fetch(index)
      worker.puts("run")
      row = worker.readline.split(",").map { |value| Float(value) }
      samples[index] << row if round >= 2
    end
  end
ensure
  workers.each(&:close)
end
puts RUBY_DESCRIPTION
names = %w[calc calendar saku_x100 chu_x100 phases illumination_x100 explain]
names.zip(*samples.map(&:transpose)).each do |name, before, after|
  a, b = median(before), median(after)
  puts format("%-18s %8.3f -> %8.3f ms (%+.2f%%)", name, a, b, (b/a - 1)*100)
end
