# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/truststore'

RSpec.describe Java::Cookbook::Truststore do
  around do |example|
    Dir.mktmpdir do |dir|
      @dir = File.realpath(dir)
      File.write(original, 'current', mode: 'w', perm: 0o640)
      File.symlink(original, target)
      example.run
    end
  end

  let(:original) { File.join(@dir, 'real') }
  let(:target) { File.join(@dir, 'cacerts') }
  let(:store) { described_class.new('/jdk', target, 'secret') }
  let(:pem) { File.read(File.expand_path('../../test/fixtures/cookbooks/test/files/java_certificate_test.pem', __dir__)) }
  let(:certificate) { OpenSSL::X509::Certificate.new(pem) }
  let(:pending) { { 'test' => certificate } }

  before do
    allow(store).to receive(:read_entries).with(original).and_return('test' => certificate)
  end

  it 'leaves the original intact and cleans up staging files on failure after deletion' do
    allow(store).to receive(:keytool) do |path, arg, *|
      expect(path).not_to eq(original)
      File.write(path, 'deleted')
      raise 'failed import' if arg == '-importcert'
    end
    expect { store.update(pending) }.to raise_error('failed import')
    expect(File.read(target)).to eq 'current'
    expect(Dir.children(@dir)).to contain_exactly('real', 'cacerts')
  end

  it 'publishes only verified replacements and preserves symlinks and permissions' do
    allow(store).to receive(:keytool) do |path, *|
      File.write(path, 'changed')
      expect(File.read(original)).to eq 'current'
      allow(store).to receive(:read_entries).with(path).and_return(pending)
    end
    store.update(pending)
    expect(File.symlink?(target)).to be true
    expect(File.read(target)).to eq 'changed'
    expect(File.stat(target).mode & 0o777).to eq 0o640
  end

  it 'rejects expired or not-yet-valid input before writing' do
    allow(Time).to receive(:now).and_return(certificate.not_before - 1)
    expect { store.changes({ 'test' => pem }, 0) }.to raise_error(/not yet valid/)
    allow(Time).to receive(:now).and_return(certificate.not_after)
    expect { store.changes({ 'test' => pem }, 0) }.to raise_error(/expires/)
  end

  it 'refuses to replace a private key entry' do
    allow(store).to receive(:read_entries).with(original).and_return('test' => :key)
    expect { store.changes({ 'test' => pem }, nil) }.to raise_error(/key entry/)
  end

  it 'passes the password through the child environment and excludes it from the error' do
    cmd = instance_double(Mixlib::ShellOut, run_command: nil, exitstatus: 1)
    expect(Mixlib::ShellOut).to receive(:new) do |*args|
      options = args.pop
      expect(args).to include('-storepass:env', 'JAVA_STORE_PASS')
      expect(args).not_to include('secret')
      expect(options[:environment]).to include('JAVA_STORE_PASS' => 'secret')
      cmd
    end
    expect { described_class.new('/jdk', target, 'secret').entries }.to raise_error(RuntimeError) do |error|
      expect(error.message).not_to include('secret')
    end
  end
end
