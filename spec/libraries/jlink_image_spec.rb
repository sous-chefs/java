# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/jlink_image'

RSpec.describe Java::Cookbook::JlinkImage do
  around do |example|
    Dir.mktmpdir do |dir|
      @dir = dir
      File.write(File.join(dir, 'release'), 'jdk-17')
      example.run
    end
  end

  let(:path) { File.join(@dir, 'runtime') }
  let(:runtime) { described_class.new(path, @dir, %w(java.sql java.base), false) }

  it 'reuses an image across reordered modules and rebuilds on JDK or option changes' do
    original = runtime.image
    expect(described_class.new(path, @dir, %w(java.base java.sql java.base), false).image).to eq(original)
    expect(described_class.new(path, @dir, %w(java.sql java.base), true).image).not_to eq(original)
    File.write(File.join(@dir, 'release'), 'jdk-17.0.1')
    expect(described_class.new(path, @dir, %w(java.sql java.base), false).image).not_to eq(original)
  end

  it 'does not publish an image when the launcher check fails' do
    Dir.mkdir(runtime.store)
    expect do
      runtime.build do |*argv|
        raise 'bad runtime' if argv.last == '-version'

        expect(argv).to include('--add-modules', 'java.base,java.sql')
        Dir.mkdir(argv.last)
      end
    end.to raise_error('bad runtime')
    expect(Dir.children(runtime.store)).to be_empty
  end

  it 'rejects unmanaged destinations and invalid modules' do
    File.symlink('/opt/unrelated', path)
    expect { runtime.check_paths! }.to raise_error(ArgumentError, /Unmanaged/)
    expect { described_class.new(path, @dir, ['bad,module'], false) }.to raise_error(ArgumentError)
  end
end
