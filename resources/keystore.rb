# frozen_string_literal: true

provides :java_keystore
unified_mode true

include Java::Cookbook::OpenJdkHelpers

property :path, String, name_property: true
property :java_version, String, default: '17'
property :java_home, String, default: lazy { default_openjdk_pkg_java_home(java_version) }
property :keystore_passwd, String, required: true, sensitive: true, callbacks: { 'must contain at least six characters' => ->(value) { value.length >= 6 } }
property :store_type, String, equal_to: %w(PKCS12 JKS), default: 'PKCS12'
property :certificates, Hash
property :bundle_file, String
property :aliases, Array
property :minimum_valid_days, Integer, callbacks: { 'must be non-negative' => ->(days) { days >= 0 } }

action :create do
  store = Java::Cookbook::Truststore.new(new_resource.java_home, new_resource.path, new_resource.keystore_passwd, store_type: new_resource.store_type)
  pending = store.changes(requested_certificates, new_resource.minimum_valid_days)
  unless pending.empty?
    converge_by("install #{pending.size} trusted certificates in #{new_resource.path}") { store.update(pending) }
  end
end

action_class do
  def requested_certificates
    if new_resource.certificates && !new_resource.bundle_file && !new_resource.aliases
      names = new_resource.certificates.keys
      values = new_resource.certificates.values
    elsif !new_resource.certificates && new_resource.bundle_file && new_resource.aliases
      names = new_resource.aliases
      bundle = ::File.read(new_resource.bundle_file)
      pattern = %r{-----BEGIN CERTIFICATE-----[a-zA-Z0-9+/=\s]+-----END CERTIFICATE-----}
      values = bundle.scan(pattern)
      raise ArgumentError, 'Invalid PEM certificate bundle' unless bundle.gsub(pattern, '').strip.empty?
    else
      raise ArgumentError, 'Specify certificates or both bundle_file and aliases'
    end

    raise ArgumentError, 'Supply one alias per certificate' if values.empty? || names.length != values.length
    raise ArgumentError, 'Invalid certificate alias' unless names.all? { |name| name.is_a?(String) && name.match?(/\A[A-Za-z0-9_.-]+\z/) }
    raise ArgumentError, 'Duplicate certificate alias' unless names.map(&:downcase).uniq.size == names.size

    names.zip(values).to_h
  end
end
