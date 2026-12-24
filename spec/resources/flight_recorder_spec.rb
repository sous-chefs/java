# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'java_flight_recorder' do
  platform 'ubuntu', '24.04'
  step_into :java_flight_recorder, :java_jvm_options

  context 'when configuring a recording' do
    recipe do
      java_flight_recorder '/etc/record.args' do
        recording_name 'service'
        recording_file '/var/log/record.jfr'
        settings 'profile'
        duration '10m'
        group 'service'
      end
    end

    it 'sets retention, output and recording parameters in a private launcher file' do
      options = 'name=service,settings=profile,filename=/var/log/record.jfr,maxage=1h,maxsize=256M,dumponexit=true,duration=10m'
      is_expected.to create_file('/etc/record.args').with(content: "\"-XX:StartFlightRecording=#{options}\"\n", group: 'service', mode: '0640')
    end
  end

  context 'when removing the configuration' do
    recipe do
      java_flight_recorder '/etc/record.args' do
        action :delete
      end
    end

    it { is_expected.to delete_file('/etc/record.args') }
  end

  context 'when the recording could overwrite its arguments' do
    recipe do
      java_flight_recorder '/etc/record.jfr' do
        recording_file '/etc/record.jfr'
      end
    end

    it { expect { chef_run }.to raise_error(ArgumentError, /separate argument and recording/) }
  end
end
