# frozen_string_literal: true

provides :java_flight_recorder
unified_mode true

property :path, String, name_property: true, regex: %r{\A/}
property :recording_file, String, regex: %r{\A/[^,[:cntrl:]]+\.jfr\z}
property :recording_name, String, default: 'application', regex: /\A[A-Za-z][\w.-]*\z/
property :settings, String, default: 'default', equal_to: %w(default profile)
property :max_age, String, default: '1h', regex: /\A[1-9]\d*[smhd]\z/
property :max_size_mb, Integer, default: 256, callbacks: { 'must be positive' => :positive?.to_proc }
property :duration, String, regex: /\A[1-9]\d*[smhd]\z/
property :group, String, default: 'root'

action :create do
  raise ArgumentError, 'Specify a recording_file for Flight Recorder' unless new_resource.recording_file
  if ::File.expand_path(new_resource.recording_file) == ::File.expand_path(new_resource.path)
    raise ArgumentError, 'Use separate argument and recording files'
  end

  parameters = [
    "name=#{new_resource.recording_name}",
    "settings=#{new_resource.settings}",
    "filename=#{new_resource.recording_file}",
    "maxage=#{new_resource.max_age}",
    "maxsize=#{new_resource.max_size_mb}M",
    'dumponexit=true',
  ]
  parameters << "duration=#{new_resource.duration}" if new_resource.duration

  java_jvm_options new_resource.path do
    options ["-XX:StartFlightRecording=#{parameters.join(',')}"]
    group new_resource.group
  end
end

action :delete do
  java_jvm_options new_resource.path do
    action :delete
  end
end
