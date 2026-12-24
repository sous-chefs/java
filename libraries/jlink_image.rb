# frozen_string_literal: true

require 'digest'
require 'tmpdir'

module Java
  module Cookbook
    class JlinkImage
      attr_reader :destination, :store, :image

      def initialize(destination, home, modules, strip_debug)
        raise ArgumentError, 'Expected a non-empty list of Java module names' unless modules.any? && modules.all? { |name| name.is_a?(String) && name.match?(/\A[A-Za-z_][\w]*(?:\.[A-Za-z_]\w*)*\z/) }

        @destination = destination
        @store = "#{destination}.images"
        @options = ['--add-modules', modules.uniq.sort.join(','), '--no-header-files', '--no-man-pages']
        @options << '--strip-debug' if strip_debug
        @binary = File.join(home, 'bin', 'jlink')
        release = File.binread(File.join(home, 'release'))
        digest = Digest::SHA256.hexdigest([File.realpath(home), release, *@options].join("\0"))
        @image = File.join(store, digest)
      end

      def check_paths!
        raise ArgumentError, "Refusing linked image store #{store}" if File.symlink?(store)
        if File.symlink?(destination)
          target = File.readlink(destination)
          raise ArgumentError, "Unmanaged link at #{destination}" unless File.dirname(target) == store && File.basename(target).match?(/\A[0-9a-f]{64}\z/)
        elsif File.exist?(destination)
          raise ArgumentError, "Refusing to replace #{destination}"
        end
      end

      def built?
        raise ArgumentError, "Refusing linked image #{image}" if File.symlink?(image)
        return false unless File.exist?(image)
        raise ArgumentError, "Incomplete runtime image #{image}" unless File.executable?(File.join(image, 'bin', 'java'))

        true
      end

      def build
        Dir.mktmpdir('.jlink-', store) do |tmp|
          output = File.join(tmp, 'runtime')
          yield @binary, *@options, '--output', output
          yield File.join(output, 'bin', 'java'), '-version'
          File.rename(output, image)
        end
      end
    end
  end
end
