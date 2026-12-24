openjdk_install node['version'] do
  install_type 'package'
end

include_recipe 'test::java_cert'

java_jlink '/opt/smoke-runtime' do
  java_version node['version'].to_s
  modules %w(java.base java.logging jdk.jfr)
end

java_jvm_options '/etc/smoke.args' do
  options ['-Xmx64m', '-Dfixture.label=Hello World']
end

java_flight_recorder '/etc/smoke-jfr.args' do
  recording_file '/root/smoke.jfr'
end
