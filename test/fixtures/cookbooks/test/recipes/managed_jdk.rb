# frozen_string_literal: true

apt_update
package 'openjdk-17-jre-headless'

archive = '/tmp/fixture-jre.tar'
execute 'pack the local runtime for an offline installation' do
  command 'home=$(dirname "$(dirname "$(readlink -f /usr/bin/java)")") && tar -cf /tmp/fixture-jre.tar -C "$(dirname "$home")" "$(basename "$home")"'
  creates archive
end

java_archive 'jdk17' do
  archive '/tmp/fixture-jre.tar'
  checksum lazy { Digest::SHA256.file('/tmp/fixture-jre.tar').hexdigest }
end

java_home_link '/opt/java/current' do
  java_home '/opt/java/jdk17'
end

java_inventory '/opt/java/inventory.json' do
  roots ['/opt/java']
end
