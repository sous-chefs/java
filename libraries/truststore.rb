# frozen_string_literal: true

require 'openssl'
require 'tmpdir'
require 'fileutils'

module Java
  module Cookbook
    class Truststore
      def initialize(java_home, path, password, store_type: nil)
        @tool = File.join(java_home, 'bin', Gem.win_platform? ? 'keytool.exe' : 'keytool')
        @path = File.symlink?(path) ? File.realpath(path) : path
        @password = password
        @store_type = store_type
      end

      def inspect
        "#<#{self.class}: #{@path}>"
      end

      def entries
        @entries ||= read_entries(@path)
      end

      def check(name, days)
        cert = entries.fetch(name.downcase) { raise "Missing certificate #{name}" }
        check_validity(name, cert, days)
      end

      def changes(certificates, days)
        certificates.each_with_object({}) do |(name, data), pending|
          cert = OpenSSL::X509::Certificate.new(data)
          check_validity(name, cert, days) if days
          current = entries[name.downcase]
          raise "Refusing to replace key entry #{name}" if current == :key

          pending[name] = cert if current&.to_der != cert.to_der
        end
      end

      def update(pending)
        stage do |path|
          pending.each do |name, cert|
            keytool(path, '-delete', '-alias', name) if entries.key?(name.downcase)
            keytool(path, '-importcert', '-noprompt', '-alias', name, input: cert.to_pem)
          end
          staged = read_entries(path)
          pending.each do |name, cert|
            raise "Failed to verify certificate #{name}" unless staged.fetch(name.downcase).to_der == cert.to_der
          end
        end
      end

      def remove(name)
        raise "Refusing to delete key entry #{name}" if entries[name.downcase] == :key

        stage { |path| keytool(path, '-delete', '-alias', name) }
      end

      private

      def check_validity(name, cert, days)
        raise "Expected trusted certificate #{name}" if cert == :key

        now = Time.now
        raise "Certificate #{name} is not yet valid" if cert.not_before > now
        raise "Certificate #{name} expires by the requested deadline (#{cert.not_after.utc})" if cert.not_after <= now + days * 86_400
      end

      def read_entries(path)
        return {} if @store_type && !File.exist?(path)

        listing = keytool(path, '-list', '-rfc').gsub("\r\n", "\n")
        listing.split(/^Alias name: /).drop(1).to_h do |entry|
          name = entry.lines.first.chomp.downcase
          pem = entry[/^-----BEGIN CERTIFICATE-----.*?^-----END CERTIFICATE-----$/m]
          cert = entry.match?(/^Entry type: trustedCertEntry$/) && pem ? OpenSSL::X509::Certificate.new(pem) : :key
          [name, cert]
        end
      end

      # Stage on the same filesystem, retaining the original file and symlink until verification succeeds.
      def stage
        Dir.mktmpdir('.java-store-', File.dirname(@path)) do |dir|
          path = File.join(dir, 'store')
          if File.exist?(@path)
            original = File.stat(@path)
            FileUtils.copy_file(@path, path)
          end
          yield path
          if original
            File.chown(original.uid, original.gid, path) unless Gem.win_platform?
            File.chmod(original.mode & 0o777, path)
          else
            File.chmod(0o600, path)
          end
          File.rename(path, @path)
          @entries = nil
        end
      end

      def keytool(path, *args, input: nil)
        args.push('-storetype', @store_type) if @store_type
        cmd = Mixlib::ShellOut.new(@tool, '-J-Duser.language=en', '-J-Duser.country=US', *args,
                                   '-keystore', path, '-storepass:env', 'JAVA_STORE_PASS',
                                   environment: { 'JAVA_STORE_PASS' => @password }, input: input)
        cmd.run_command
        raise "keytool #{args.first} failed for #{@path} (exit #{cmd.exitstatus})" unless cmd.exitstatus == 0

        cmd.stdout
      end
    end
  end
end
