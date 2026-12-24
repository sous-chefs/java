# frozen_string_literal: true

{
  'zulu-21.0.7-21.42.19' => 'Zulu',
  'microsoft-21.0.7' => 'Microsoft',
  'graalvm-21.0.7' => 'GraalVM',
}.each do |home, vendor|
  describe command("/usr/lib/jvm/#{home}/bin/java -version") do
    its('exit_status') { should eq 0 }
    its('stderr') { should include('21.0.7', vendor) }
  end
end

describe command('/usr/lib/jvm/java-17-corretto/amazon-corretto-17.0.12.7.1-linux-*/bin/java -version') do
  its('exit_status') { should eq 0 }
  its('stderr') { should include('Corretto', '17.0.12') }
end
