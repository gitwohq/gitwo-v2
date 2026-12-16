# frozen_string_literal: true

# A single parser for discovery and the mise runtime. Do not resolve aliases or
# remove interior whitespace; only exact MRI versions are supported.
module GitwoRubyVersion
  module_function

  def normalize(value)
    value.to_s.b[/\A[ \t\r\n]*(?:ruby-)?([0-9]+\.[0-9]+\.[0-9]+)[ \t\r\n]*\z/, 1]
  end
end

if $PROGRAM_NAME == __FILE__
  version = GitwoRubyVersion.normalize(File.binread(ARGV.fetch(0)))
  exit 1 unless version
  puts version
end
