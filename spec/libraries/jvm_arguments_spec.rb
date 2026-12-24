# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/jvm_arguments'

RSpec.describe Java::Cookbook::JvmArguments do
  it 'quotes each option separately and preserves spaces, double quotes and backslashes' do
    expect(described_class.render(['-Xmx64m', '-Dfoo=a b"c\\d'])).to eq(<<~'ARGS')
      "-Xmx64m"
      "-Dfoo=a b\"c\\d"
    ARGS
  end

  it 'rejects malformed input' do
    [[], [nil], ['file.jar'], ["-Xmx1g\n-jar"]].each do |options|
      expect { described_class.render(options) }.to raise_error(ArgumentError)
    end
  end
end
