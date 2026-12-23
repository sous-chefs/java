# frozen_string_literal: true

property :archive_cache_dir, String, default: lazy { Chef::Config[:file_cache_path] }
property :archive_mode, String, default: '0644', regex: /\A0[0-7]{3}\z/
property :strip_components, Integer, default: 1, callbacks: { 'must be nonnegative' => proc { |n| n >= 0 } }
property :manage_profile, [true, false], default: true
property :profile_path, String, default: '/etc/profile.d/java.sh'
