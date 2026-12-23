# frozen_string_literal: true

require 'spec_helper'

describe 'OpenJDK controls' do
  platform 'ubuntu', '24.04'
  step_into :openjdk_install, :openjdk_source_install, :openjdk_pkg_install

  context 'with a package mirror' do
    recipe do
      openjdk_install '17' do
        install_type 'package'
        repository_name 'mirror'
        repository_uri 'https://mirror.example.org/java'
        repository_distribution 'noble'
        repository_components ['main']
        pkg_names %w(custom-jdk custom-jre)
        pkg_version %w(17.1 17.2)
        package_options '--no-install-recommends'
        skip_alternatives true
      end
    end
    it { is_expected.to add_apt_repository('mirror').with(uri: 'https://mirror.example.org/java', distribution: 'noble', components: ['main']) }
    it { is_expected.to install_package(%w(custom-jdk custom-jre)).with(version: %w(17.1 17.2), options: ['--no-install-recommends']) }
  end

  context 'removing a mirror' do
    recipe do
      openjdk_install '17' do
        install_type 'package'
        repository_name 'mirror'
        repository_uri 'https://mirror.example.org/java'
        action :remove
      end
    end
    it { is_expected.to remove_apt_repository('mirror').with(uri: 'https://mirror.example.org/java') }
  end

  context 'with unmanaged package sources' do
    recipe do
      openjdk_install '17' do
        install_type 'package'
        manage_repository false
        action [:install, :remove]
      end
    end
    it { is_expected.not_to add_apt_repository('openjdk-r-ppa') }
    it { is_expected.not_to remove_apt_repository('openjdk-r-ppa') }
  end

  context 'with a custom archive' do
    recipe do
      openjdk_install '17' do
        install_type 'source'
        url 'https://mirror.example.org/openjdk.zip?build=11'
        checksum 'a' * 64
        java_home '/opt/Java 17'
        archive_mode '0640'
        archive_cache_dir '/srv/cache'
        strip_components 0
        profile_path '/etc/profile.d/custom.sh'
      end
    end
    it { is_expected.to create_remote_file('/srv/cache/openjdk.zip').with(mode: '0640') }
    it { expect(chef_run.archive_file('/srv/cache/openjdk.zip').strip_components).to eq(0) }
    it { is_expected.to create_file('/etc/profile.d/custom.sh').with(content: "export JAVA_HOME=/opt/Java\\ 17\n") }
  end

  context 'with an externally managed profile' do
    recipe do
      openjdk_install '17' do
        install_type 'source'
        manage_profile false
      end
    end
    it { is_expected.not_to create_file('/etc/profile.d/java.sh') }
  end

  context 'retiring a custom Java version' do
    recipe do
      openjdk_install '99' do
        install_type 'source'
        java_home '/opt/retired'
        manage_profile false
        skip_alternatives true
        bin_cmds ['java']
        action :remove
      end
    end
    it { is_expected.not_to delete_file('/etc/profile.d/java.sh') }
  end
end
