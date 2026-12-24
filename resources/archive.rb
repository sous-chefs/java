# frozen_string_literal: true

provides :java_archive
unified_mode true

property :install_name, String, name_property: true, regex: /\A[\w][\w.+-]*\z/
property :root, String, default: '/opt/java', regex: %r{\A(?:/(?!\.{1,2}(?:/|\z))[\w.+-]+)+\z}
property :archive, String, required: [:install], regex: %r{\A/}
property :checksum, String, required: [:install], regex: /\A[0-9a-f]{64}\z/

action :install do
  home = archive_home
  if ::File.exist?(home) || ::File.symlink?(home)
    digest = Java::Cookbook::ManagedJdk.managed_checksum(home)
    unless digest == new_resource.checksum && Java::Cookbook::ManagedJdk.usable?(home)
      raise ArgumentError, 'Use a new installation name for a changed or damaged Java home'
    end
    next
  end

  Java::Cookbook::ManagedJdk.check_archive(new_resource.archive, new_resource.checksum)
  directory new_resource.root do
    recursive true
    mode '0755'
    only_if { !::File.directory?(new_resource.root) }
  end

  converge_by("Install verified Java archive in #{home}") do
    Java::Cookbook::ManagedJdk.install(home, new_resource.archive, new_resource.checksum)
  end
end

action :remove do
  home = archive_home
  next unless ::File.exist?(home) || ::File.symlink?(home)

  Java::Cookbook::ManagedJdk.check_removal(home)
  directory home do
    recursive true
    action :delete
  end
end

action_class do
  def archive_home
    root = new_resource.root
    Java::Cookbook::ManagedJdk.canonical_root!(root)

    ::File.join(root, new_resource.install_name)
  end
end
