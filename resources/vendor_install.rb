# frozen_string_literal: true

provides :java_vendor_install
unified_mode true

property :full_version, String, name_property: true, regex: /\A[1-9]\d+(?:\.\d+){2,3}\z/
property :vendor, Symbol, required: true, equal_to: [:zulu, :microsoft, :graalvm]
property :checksum, String, required: [:install], regex: /\A[0-9a-f]{64}\z/
property :zulu_build, String, regex: /\A\d+(?:\.\d+){2}\z/
property :url, String, regex: %r{\Ahttps://[^\s/]+/\S+\.tar\.gz\z}
property :install_root, String, default: '/usr/lib/jvm', regex: %r{\A(?:/(?!\.{1,2}(?:/|\z))[\w.+-]+)+\z}
property :skip_alternatives, [true, false], default: false
property :bin_cmds, Array, default: %w(java javac jar javadoc keytool jlink)

use 'partial/_linux'
use 'partial/_java_home'

action :install do
  manage_jdk(:install)
end

action :remove do
  manage_jdk(:remove)
end

action_class do
  def major
    new_resource.full_version.split('.').first
  end

  def archive_url
    arch = case node['kernel']['machine']
           when 'aarch64', 'arm64' then 'aarch64'
           when 'x86_64', 'amd64' then 'x64'
           else raise ArgumentError, 'Unsupported Linux JDK architecture'
           end

    version = new_resource.full_version
    case new_resource.vendor
    when :zulu
      "https://cdn.azul.com/zulu/bin/zulu#{new_resource.zulu_build}-ca-jdk#{version}-linux_#{arch}.tar.gz"
    when :microsoft
      "https://aka.ms/download-jdk/microsoft-jdk-#{version}-linux-#{arch}.tar.gz"
    when :graalvm
      "https://download.oracle.com/graalvm/#{major}/archive/graalvm-jdk-#{version}_linux-#{arch}_bin.tar.gz"
    end
  end

  def manage_jdk(operation)
    if new_resource.vendor == :zulu
      raise ArgumentError, 'Specify zulu_build for Azul Zulu' unless new_resource.zulu_build
    elsif new_resource.zulu_build
      raise ArgumentError, 'zulu_build applies only to Azul Zulu'
    end

    id = [new_resource.vendor, new_resource.full_version, new_resource.zulu_build].compact.join('-')
    source = new_resource.url || archive_url if operation == :install
    openjdk_source_install id do
      version major
      url source if source
      checksum new_resource.checksum if operation == :install
      java_home ::File.join(new_resource.install_root, id)
      java_home_owner new_resource.java_home_owner
      java_home_group new_resource.java_home_group
      java_home_mode new_resource.java_home_mode
      bin_cmds new_resource.bin_cmds
      skip_alternatives new_resource.skip_alternatives
      alternatives_priority new_resource.alternatives_priority
      reset_alternatives new_resource.reset_alternatives
      default new_resource.default
      manage_profile false
      action operation
    end
  end
end
