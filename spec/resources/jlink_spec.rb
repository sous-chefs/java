# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/jlink_image'

RSpec.describe 'java_jlink' do
  platform 'ubuntu', '24.04'
  step_into :java_jlink

  recipe do
    java_jlink '/opt/ci' do
      java_home '/opt/jdk'
      modules %w(java.base java.sql)
    end
  end

  it 'links an existing image without rebuilding' do
    runtime = instance_double(Java::Cookbook::JlinkImage, check_paths!: nil, store: '/opt/ci.images', destination: '/opt/ci', built?: true, image: '/opt/ci.images/current')
    expect(Java::Cookbook::JlinkImage).to receive(:new).with('/opt/ci', '/opt/jdk', %w(java.base java.sql), false).and_return(runtime)
    expect(runtime).not_to receive(:build)
    is_expected.to create_link('/opt/ci').with(to: '/opt/ci.images/current')
  end
end
