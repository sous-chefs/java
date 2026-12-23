# frozen_string_literal: true

property :repository_uri, String
property :repository_name, String, default: 'openjdk-r-ppa'
property :repository_distribution, String
property :repository_components, Array
property :manage_repository, [true, false], default: true
property :package_options, [String, Array]
