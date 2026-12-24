# frozen_string_literal: true

provides :java_jlink
unified_mode true
include Java::Cookbook::OpenJdkHelpers

property :path, String, name_property: true, regex: %r{\A/.+[^/]\z}
property :java_version, String, default: '17'
property :java_home, String, default: lazy { default_openjdk_pkg_java_home(java_version) }
property :modules, Array, default: ['java.base']
property :strip_debug, [true, false], default: false

action :create do
  runtime = Java::Cookbook::JlinkImage.new(new_resource.path, new_resource.java_home, new_resource.modules, new_resource.strip_debug)
  runtime.check_paths!

  directory runtime.store do
    owner 'root'
    group 'root'
    mode '0755'
  end

  unless runtime.built?
    converge_by("Build and verify Java runtime #{runtime.image}") do
      runtime.build { |*argv| shell_out!(*argv) }
    end
  end

  link runtime.destination do
    to runtime.image
  end
end
