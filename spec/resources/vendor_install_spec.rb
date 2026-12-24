# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'java_vendor_install' do
  platform 'ubuntu', '24.04'
  step_into :java_vendor_install

  {
    zulu: 'https://cdn.azul.com/zulu/bin/zulu21.42.19-ca-jdk21.0.7-linux_ARCH.tar.gz',
    microsoft: 'https://aka.ms/download-jdk/microsoft-jdk-21.0.7-linux-ARCH.tar.gz',
    graalvm: 'https://download.oracle.com/graalvm/21/archive/graalvm-jdk-21.0.7_linux-ARCH_bin.tar.gz',
  }.each do |distribution, url|
    { 'aarch64' => 'aarch64', 'x86_64' => 'x64' }.each do |machine, arch|
      context "#{distribution} on #{machine}" do
        automatic_attributes['kernel']['machine'] = machine

        recipe do
          java_vendor_install '21.0.7' do
            vendor distribution
            zulu_build '21.42.19' if distribution == :zulu
            checksum 'a' * 64
            skip_alternatives true
          end
        end

        it 'selects the pinned archive, verifies its checksum and keeps a separate home' do
          id = distribution == :zulu ? 'zulu-21.0.7-21.42.19' : "#{distribution}-21.0.7"
          expect(chef_run).to install_openjdk_source_install(id).with(
            version: '21', url: url.sub('ARCH', arch), checksum: 'a' * 64, java_home: "/usr/lib/jvm/#{id}",
            manage_profile: false, skip_alternatives: true, strip_components: 1
          )
        end
      end
    end
  end

  context 'with a mirror' do
    recipe do
      java_vendor_install '17.0.7' do
        vendor :microsoft
        url 'https://example.org/jdk.tar.gz'
        checksum 'b' * 64
        install_root '/opt/jdks'
        default false
      end
    end

    it 'allows a custom endpoint without changing the distribution identity' do
      expect(chef_run).to install_openjdk_source_install('microsoft-17.0.7').with(
        url: 'https://example.org/jdk.tar.gz', java_home: '/opt/jdks/microsoft-17.0.7', default: false
      )
    end
  end

  context 'removing one version' do
    recipe do
      java_vendor_install '21.0.7' do
        vendor :graalvm
        action :remove
      end
    end

    it 'does not require an archive checksum to remove a JDK' do
      expect(chef_run).to remove_openjdk_source_install('graalvm-21.0.7').with(
        java_home: '/usr/lib/jvm/graalvm-21.0.7', manage_profile: false
      )
    end
  end

  context 'without a Zulu build' do
    recipe do
      java_vendor_install '21.0.7' do
        vendor :zulu
        checksum 'a' * 64
      end
    end

    it 'rejects an ambiguous Zulu archive' do
      expect { chef_run }.to raise_error(ArgumentError, /zulu_build/)
    end
  end

  context 'missing a checksum' do
    recipe do
      java_vendor_install '21.0.7' do
        vendor :microsoft
      end
    end

    it 'requires a digest even when using the vendor endpoint' do
      expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /checksum/)
    end
  end

  context 'with an invalid release directory' do
    recipe do
      java_vendor_install '21.0.7/../../other' do
        vendor :graalvm
        action :remove
      end
    end

    it 'rejects a path in place of a version' do
      expect { chef_run }.to raise_error(Chef::Exceptions::ValidationFailed, /full_version/)
    end
  end
end
