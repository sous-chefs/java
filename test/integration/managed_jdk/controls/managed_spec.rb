# frozen_string_literal: true

describe file('/opt/java/current') do
  it { should be_symlink }
  its('link_path') { should eq '/opt/java/jdk17' }
end

describe command('/opt/java/current/bin/java -version') do
  its('exit_status') { should eq 0 }
  its('stderr') { should match(/version "17/) }
end

describe json('/opt/java/inventory.json') do
  its([0, 'java_home']) { should eq '/opt/java/jdk17' }
  its([0, 'java_version']) { should match(/^17/) }
  its([1]) { should be_nil }
end
