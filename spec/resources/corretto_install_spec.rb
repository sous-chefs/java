# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'corretto_install' do
  let(:runner) { ChefSpec::SoloRunner.new(platform: 'ubuntu', version: '24.04', step_into: ['corretto_install']) }
  let(:converge) { runner.converge('test::corretto_spec') }

  it 'downloads the Corretto archive' do
    expect(converge).to create_remote_file(::File.join(Chef::Config[:file_cache_path], 'corretto.tar.gz'))
  end

  it 'creates a Debian jinfo file' do
    expect(converge).to create_template('/usr/lib/jvm/.java-17-corretto.jinfo')
  end
end

RSpec.describe 'pinning Corretto' do
  platform 'ubuntu', '24.04'
  step_into :corretto_install

  recipe do
    corretto_install '17' do
      full_version '17.0.12.7.1'
    end
  end

  it 'uses the pinned release for both the archive and the Java location' do
    dir = 'amazon-corretto-17.0.12.7.1-linux-x64'
    expect(chef_run).to create_remote_file(::File.join(Chef::Config[:file_cache_path], "#{dir}.tar.gz"))
      .with(source: ["https://corretto.aws/downloads/resources/17.0.12.7.1/#{dir}.tar.gz"])
    expect(chef_run.template('/usr/lib/jvm/.java-17-corretto.jinfo').variables[:app_dir]).to eq("/usr/lib/jvm/java-17-corretto/#{dir}")
  end
end

RSpec.describe 'Corretto release validation' do
  platform 'ubuntu', '24.04'
  step_into :corretto_install

  context 'when the pin does not match the major' do
    recipe do
      corretto_install '17' do
        full_version '11.0.15.9.1'
      end
    end

    it 'rejects the mismatch before selecting a vendor archive' do
      expect { chef_run }.to raise_error(ArgumentError, /requested Corretto major/)
    end
  end

  context 'using a private mirror' do
    recipe do
      corretto_install '17' do
        url 'https://example.org/build.tar.gz'
        full_version '17.0.12.7.1'
      end
    end

    it 'respects an explicit URL' do
      expect(chef_run).to create_remote_file(::File.join(Chef::Config[:file_cache_path], 'build.tar.gz'))
        .with(source: ['https://example.org/build.tar.gz'])
    end
  end
end
