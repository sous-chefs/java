# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/managed_jdk'

describe Java::Cookbook::ManagedJdk do
  around do |example|
    Dir.mktmpdir do |dir|
      @root = File.realpath(dir)
      example.run
    end
  end

  let(:home) { File.join(@root, 'jdk17') }

  it 'includes nested Corretto and source homes only once each' do
    %w(corretto openjdk).each do |vendor|
      path = File.join(@root, "java-17-#{vendor}", 'release-17')
      FileUtils.mkdir_p(File.join(path, 'bin'))
      File.write(File.join(path, 'release'), 'JAVA_VERSION="17.0.1"')
      FileUtils.touch(File.join(path, 'bin/java'))
      File.chmod(0755, File.join(path, 'bin/java'))
      File.symlink(path, File.join(@root, vendor))
    end
    expect(described_class.inventory([@root]).map { |row| row['java_version'] }).to eq %w(17.0.1 17.0.1)
  end

  it 'rejects a symlinked ancestor before creating any directories' do
    File.symlink(@root, home)
    expect { described_class.canonical_root!(File.join(home, 'new')) }.to raise_error(ArgumentError, /canonical/)
  end

  it 'refuses unmanaged homes and homes still selected by a sibling link' do
    Dir.mkdir(home)
    expect { described_class.check_removal(home) }.to raise_error(ArgumentError, /unmanaged/)
    File.write(described_class.marker(home), JSON.generate(home: home, sha256: 'a' * 64))
    expect { described_class.check_removal(home) }.not_to raise_error
    File.symlink(home, File.join(@root, 'current'))
    expect { described_class.check_removal(home) }.to raise_error(ArgumentError, /still linked/)
  end
end
