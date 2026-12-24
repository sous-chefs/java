# frozen_string_literal: true

provides :java_inventory
unified_mode true

property :inventory_path, String, name_property: true, regex: %r{\A/}
property :roots, Array, default: %w(/usr/lib/jvm /opt/java), callbacks: {
  'must be absolute directories' => ->(values) { values.all? { |path| path.is_a?(String) && path.start_with?('/') } },
}

action :create do
  records = Java::Cookbook::ManagedJdk.inventory(new_resource.roots)
  file new_resource.inventory_path do
    content JSON.generate(records) + "\n"
    mode '0644'
    atomic_update true
  end
end
