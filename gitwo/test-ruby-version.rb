# frozen_string_literal: true

require 'tmpdir'
require 'open3'
require_relative 'ruby-version'

cases = {
  "3.4.4\n" => '3.4.4',
  "ruby-3.4.4\n" => '3.4.4',
  " ruby-3.3.14\r\n" => '3.3.14',
  '3.3.14' => '3.3.14',
  '' => nil,
  '3.4' => nil,
  'latest' => nil,
  'jruby-9.4.12.0' => nil,
  'ruby-3.4.4-preview1' => nil,
  'ruby-ruby-3.4.4' => nil,
  "3.4.\n4" => nil,
  "ruby-3.4.4\x00" => nil,
  "ruby-3.4.4\n3.3.14" => nil,
  'ruby-3.4.4; echo unsafe' => nil
}
Dir.mktmpdir('gitwo-ruby-version') do |dir|
  path = File.join(dir, '.ruby-version')
  cases.each do |input, expected|
    actual = GitwoRubyVersion.normalize(input)
    abort "Normalization mismatch for #{input.inspect}" unless actual == expected
    File.binwrite(path, input)
    output, status = Open3.capture2(RbConfig.ruby, File.join(__dir__, 'ruby-version.rb'), path)
    abort "CLI mismatch for #{input.inspect}" unless status.success? == !expected.nil? && output == (expected ? "#{expected}\n" : '')
  end
end
puts "[PASS] MRI version parser and CLI: #{cases.size} cases"
