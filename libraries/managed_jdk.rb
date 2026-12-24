# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'json'
require 'tmpdir'

module Java
  module Cookbook
    module ManagedJdk
      module_function

      def usable?(home)
        File.file?(File.join(home, 'release')) && File.executable?(File.join(home, 'bin/java')) && File.file?(File.join(home, 'bin/java'))
      end

      def inventory(roots)
        homes = roots.flat_map do |root|
          next [] unless File.directory?(root)

          children = Dir.children(root).map { |name| File.join(root, name) }
          nested = children.flat_map do |entry|
            next [] unless File.basename(entry).match?(/\Ajava-\d+-(?:corretto|openjdk)\z/) && File.directory?(entry)

            Dir.children(entry).map { |name| File.join(entry, name) }
          end
          [root] + children + nested
        end
        homes.select { |home| usable?(home) }.map { |home| File.realpath(home) }.uniq.sort.map do |home|
          details = { 'java_home' => home }
          File.foreach(File.join(home, 'release')) do |line|
            match = line.match(/\A(JAVA_VERSION|IMPLEMENTOR|OS_ARCH|JAVA_RUNTIME_VERSION)="([^"]*)"\s*\z/)
            details[match[1].downcase] = match[2] if match
          end
          details
        end
      end

      def canonical_root!(root)
        path = root
        path = File.dirname(path) until File.exist?(path) || File.symlink?(path)
        return if !File.symlink?(path) && File.directory?(path) && File.realpath(path) == path

        raise ArgumentError, 'Use a canonical Java install root'
      end

      def marker(home)
        File.join(home, '.chef-java-archive')
      end

      def managed_checksum(home)
        path = marker(home)
        if File.symlink?(home) || !File.directory?(home) || File.symlink?(path) || !File.file?(path)
          raise ArgumentError, "Refusing unmanaged Java home #{home}"
        end

        info = JSON.parse(File.read(path))
        unless info['home'] == home && info['sha256'].to_s.match?(/\A[0-9a-f]{64}\z/)
          raise ArgumentError, 'Invalid Java archive marker'
        end

        info['sha256']
      end

      def check_archive(path, checksum)
        unless File.file?(path) && Digest::SHA256.file(path).hexdigest == checksum
          raise ArgumentError, 'Missing Java archive or invalid SHA-256'
        end
      end

      def install(home, path, checksum)
        root = File.dirname(home)
        Dir.mktmpdir('.java-stage-', root) do |tmp|
          archive = File.join(tmp, 'jdk.tar')
          FileUtils.copy_file(path, archive)
          check_archive(archive, checksum)
          stage = File.join(tmp, 'home')
          Dir.mkdir(stage, 0755)
          Mixlib::ShellOut.new('tar', '-xf', archive, '--strip-components=1', '--no-same-owner', '-C', stage).run_command.error!
          raise ArgumentError, 'Invalid Java home in archive' unless usable?(stage)
          raise ArgumentError, 'Archive already has a marker' if File.exist?(marker(stage)) || File.symlink?(marker(stage))

          File.write(marker(stage), JSON.generate('home' => home, 'sha256' => checksum), mode: 'wx')
          raise ArgumentError, 'Java home already exists' if File.exist?(home) || File.symlink?(home)

          File.rename(stage, home)
        end
      end

      def check_removal(home)
        managed_checksum(home)
        Dir.children(File.dirname(home)).each do |name|
          entry = File.join(File.dirname(home), name)
          raise ArgumentError, "Java home still linked by #{entry}" if File.symlink?(entry) && File.identical?(entry, home)
        end
      end
    end
  end
end
