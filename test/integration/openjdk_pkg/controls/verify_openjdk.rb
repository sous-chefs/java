java_version = input('java_version', description: 'Which version of java should be installed')

control 'Java is installed & linked correctly' do
  impact 1.0
  title 'Installed'
  desc 'Java is installed & linked correctly'
  describe command('java -version 2>&1') do
    its('stdout') { should match java_version.to_s }
  end

  describe command('update-alternatives --display java') do
    its('stdout') { should match %r{/usr/lib/jvm/java} }
  end
end

describe command('/opt/smoke-runtime/bin/java --list-modules') do
  its('exit_status') { should eq 0 }
  its('stdout') { should include 'java.logging@' }
  its('stdout') { should include 'jdk.jfr@' }
  its('stdout') { should_not include 'java.desktop@' }
end

describe command('/opt/smoke-runtime/bin/java @/etc/smoke.args -XshowSettings:properties -version') do
  its('exit_status') { should eq 0 }
  its('stderr') { should include 'fixture.label = Hello World' }
end

describe command('/opt/smoke-runtime/bin/java @/etc/smoke-jfr.args -version && jfr summary /root/smoke.jfr') do
  its('exit_status') { should eq 0 }
  its('stdout') { should include 'Version:' }
end
