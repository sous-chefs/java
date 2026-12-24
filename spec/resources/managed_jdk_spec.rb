# frozen_string_literal: true

require 'spec_helper'

describe 'Managed Java archives' do
  platform 'debian', '12'
  step_into :java_archive, :java_home_link, :java_inventory

  context 'local installation' do
    recipe do
      java_archive 'jdk17' do
        archive '/srv/jdk17.tar.gz'
        checksum 'a' * 64
      end
    end

    it 'checks the archive before extracting' do
      expect { chef_run }.to raise_error(ArgumentError, /archive/)
    end
  end

  context 'unmanaged deletion' do
    recipe { java_archive('jdk17') { action :remove } }

    it 'leaves missing homes alone' do
      expect(chef_run).not_to delete_directory('/opt/java/jdk17')
    end
  end

  context 'missing runtime' do
    recipe { java_home_link('/opt/java/current') { java_home '/opt/java/missing' } }

    it 'refuses a dangling link' do
      expect { chef_run }.to raise_error(ArgumentError, /Java home/)
    end
  end

  context 'inventory' do
    recipe do
      java_inventory '/tmp/inventory.json' do
        roots ['/opt/no-jdks']
      end
    end

    it 'renders a stable empty list' do
      expect(chef_run).to create_file('/tmp/inventory.json').with(content: "[]\n")
    end
  end
end
