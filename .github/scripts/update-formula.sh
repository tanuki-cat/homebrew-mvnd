#!/usr/bin/env bash
set -euo pipefail

exec ruby - "${FORMULA:-Formula/mvnd.rb}" "${1:?usage: update-formula.sh <version>}" <<'RUBY'
require "open3"
require "tempfile"

path, target = ARGV
abort "Expected a stable X.Y.Z version" unless target.match?(/\A\d+\.\d+\.\d+\z/)
source = File.read(path)
versions = source.scan(/^  version "(\d+\.\d+\.\d+)"$/).flatten
abort "Expected exactly one version" unless versions.size == 1
current = versions.first
if Gem::Version.new(target) <= Gem::Version.new(current)
  puts "No upgrade from #{current} to #{target}"
  exit
end

platforms = %w[darwin-amd64 darwin-aarch64 linux-amd64 linux-aarch64]
prefix = 'https://downloads.apache.org/maven/mvnd/#{version}/maven-mvnd-#{version}-'
pair = /^( +)url "#{Regexp.escape(prefix)}([\w-]+)\.zip"\n\1sha256 "[a-f0-9]{64}"$/
unless source.scan(pair).map(&:last).sort == platforms.sort && source.scan(/^ +url "/).size == platforms.size
  abort "Unexpected platform URLs or checksums"
end

updated = source.sub(%Q(  version "#{current}"), %Q(  version "#{target}")).sub(/^  revision \d+\n/, "")
updated.gsub!(pair) do |entry|
  platform = Regexp.last_match(2)
  file = "maven-mvnd-#{target}-#{platform}.zip"
  url = "https://downloads.apache.org/maven/mvnd/#{target}/#{file}.sha256"
  body, status = Open3.capture2("curl", "-fsSL", "--retry", "3", "--max-time", "30", url)
  abort "Failed to download #{url}" unless status.success?
  digest = body.strip.match(/\A([a-fA-F0-9]{64})(?:[ \t]+\*?#{Regexp.escape(file)})?\z/)
  abort "Invalid checksum for #{file}" unless digest
  entry.sub(/[a-f0-9]{64}/, digest[1].downcase)
end

Tempfile.create(["mvnd", ".rb"], File.dirname(path)) do |tmp|
  tmp.write(updated)
  tmp.chmod(File.stat(path).mode & 0777)
  tmp.close
  abort "Invalid formula" unless system("ruby", "-c", tmp.path)
  File.rename(tmp.path, path)
end
puts "Updated #{path} from #{current} to #{target}"
RUBY
