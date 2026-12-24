# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/truststore'

RSpec.describe 'java_keystore' do
  let(:runner) { ChefSpec::SoloRunner.new(platform: 'ubuntu', version: '24.04', step_into: ['java_keystore']) }
  let(:pem) { File.read(File.expand_path('../../test/fixtures/cookbooks/test/files/java_certificate_test.pem', __dir__)) }
  let(:store) { Java::Cookbook::Truststore.new('/jdk', '/keystore', 'secret', store_type: 'PKCS12') }

  before do
    allow(Java::Cookbook::Truststore).to receive(:new).and_return(store)
    allow(store).to receive(:entries).and_return({})
  end

  def converge_bundle(data, names)
    allow(File).to receive(:read).and_call_original
    allow(File).to receive(:read).with('/bundle.pem').and_return(data)
    runner.converge_block do
      java_keystore '/app.p12' do
        keystore_passwd 'secret'
        bundle_file '/bundle.pem'
        aliases names
      end
    end
  end

  it 'adds all aliases in a single transaction' do
    expect(store).to receive(:update).with(hash_including('ca', 'backup'))
    converge_bundle(pem + "\n" + pem, %w(ca backup))
  end

  it 'leaves unrelated and matching entries untouched' do
    allow(store).to receive(:entries).and_return('ca' => OpenSSL::X509::Certificate.new(pem), 'other' => :key)
    expect(store).not_to receive(:update)
    converge_bundle(pem, %w(ca))
  end

  it 'accepts explicit aliases and inline certificates' do
    data = pem
    expect(Java::Cookbook::Truststore).to receive(:new).with('/jdk', '/app.jks', 'secret', store_type: 'JKS').and_return(store)
    expect(store).to receive(:update).with(hash_including('ca'))
    runner.converge_block do
      java_keystore '/app.jks' do
        java_home '/jdk'
        store_type 'JKS'
        keystore_passwd 'secret'
        certificates 'ca' => data
      end
    end
  end

  it 'rejects an incomplete bundle without staging any changes' do
    expect(store).not_to receive(:update)
    expect { converge_bundle(pem + "\n-----BEGIN CERTIFICATE-----", %w(ca)) }.to raise_error(ArgumentError, /Invalid PEM/)
  end

  it 'requires one unique alias for each certificate' do
    expect { converge_bundle(pem, []) }.to raise_error(ArgumentError, /one alias/)
  end

  it 'rejects case-insensitive duplicate aliases' do
    expect { converge_bundle(pem + "\n" + pem, %w(ca CA)) }.to raise_error(ArgumentError, /Duplicate/)
  end
end
