# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/truststore'

RSpec.describe 'java_certificate' do
  let(:runner) { ChefSpec::SoloRunner.new(platform: 'ubuntu', version: '24.04', step_into: ['java_certificate']) }
  let(:pem) { File.read(File.expand_path('../../test/fixtures/cookbooks/test/files/java_certificate_test.pem', __dir__)) }
  let(:store) { Java::Cookbook::Truststore.new('/jdk', '/keystore', 'secret') }
  let(:listing) { "Alias name: Sample.1\nEntry type: trustedCertEntry\n#{pem}" }

  before do
    allow(Java::Cookbook::Truststore).to receive(:new).and_return(store)
    allow(store).to receive(:keytool).and_return(listing)
  end

  it 'installs a new certificate in the default store' do
    expect(store).to receive(:update).with(hash_including('java_certificate_test'))
    runner.converge('test::certificate_spec')
  end

  it 'leaves a matching certificate alone when keytool returns CRLF' do
    allow(store).to receive(:keytool).and_return(listing.sub('Sample.1', 'java_certificate_test').gsub("\n", "\r\n"))
    expect(store).not_to receive(:update)
    runner.converge('test::certificate_spec')
  end

  it 'does not delete an alias when only a longer alias is present' do
    expect(store).not_to receive(:remove)
    runner.converge_block { java_certificate('sample') { action :remove } }
  end

  it 'deletes an exact case-insensitive alias with punctuation' do
    expect(store).to receive(:remove).with('sample.1')
    runner.converge_block { java_certificate('sample.1') { action :remove } }
  end

  it 'checks the actual installed certificate without updating it' do
    allow(Time).to receive(:now).and_return(Time.utc(2036, 10, 1))
    expect(store).not_to receive(:update)
    expect do
      runner.converge_block do
        java_certificate 'sample.1' do
          minimum_valid_days 10
          action :check
        end
      end
    end.to raise_error(RuntimeError, /expires/)
  end
end
