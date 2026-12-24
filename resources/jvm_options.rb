# frozen_string_literal: true

provides :java_jvm_options
unified_mode true

property :path, String, name_property: true, regex: %r{\A/}
property :options, Array, sensitive: true
property :owner, String, default: 'root'
property :group, String, default: 'root'
property :mode, String, default: '0640', regex: /\A0[0-7]{3}\z/

action :create do
  arguments = Java::Cookbook::JvmArguments.render(new_resource.options || [])

  file new_resource.path do
    content arguments
    owner new_resource.owner
    group new_resource.group
    mode new_resource.mode
    sensitive true
    atomic_update true
    backup false
  end
end

action :delete do
  file new_resource.path do
    sensitive true
    backup false
    action :delete
  end
end
