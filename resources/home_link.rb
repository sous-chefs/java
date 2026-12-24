# frozen_string_literal: true

provides :java_home_link
unified_mode true

property :link_path, String, name_property: true, regex: %r{\A/}
property :java_home, String, required: [:create], regex: %r{\A/}

action :create do
  path = new_resource.link_path
  raise ArgumentError, 'Expected a usable Java home' unless Java::Cookbook::ManagedJdk.usable?(new_resource.java_home)
  raise ArgumentError, 'Refusing to replace a non-link' if ::File.exist?(path) && !::File.symlink?(path)

  target = ::File.realpath(new_resource.java_home)
  raise ArgumentError, 'Link must be separate from its target' if target == ::File.expand_path(path)

  link path do
    to target
  end
end

action :delete do
  link new_resource.link_path do
    action :delete
    only_if { ::File.symlink?(new_resource.link_path) }
  end
end
