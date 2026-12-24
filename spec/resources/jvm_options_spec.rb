# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'java_jvm_options' do
  platform 'ubuntu', '24.04'
  step_into :java_jvm_options

  recipe do
    java_jvm_options '/etc/service.args' do
      options ['-Xmx64m', '-Dfoo=a b']
      group 'service'
    end

    java_jvm_options '/etc/old.args' do
      action :delete
    end
  end

  it 'writes an atomic private argument file' do
    is_expected.to create_file('/etc/service.args').with(
      content: "\"-Xmx64m\"\n\"-Dfoo=a b\"\n", group: 'service', mode: '0640', atomic_update: true, sensitive: true, backup: false
    )
  end

  it { is_expected.to delete_file('/etc/old.args').with(backup: false) }
end
