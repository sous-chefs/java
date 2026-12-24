# frozen_string_literal: true

# SHA-256 values from the vendors' 21.0.7 archive metadata.
arm = %w(aarch64 arm64).include?(node['kernel']['machine'])
archives = {
  zulu: arm ? '9551425e5283f97edea08062c617d56aea850c62f005e4d9b17b500065f5a1a6' : '9efbda608fd3d1b2af293cad07c307b48b8aa148161ba6b6932d9cd5cc264e82',
  microsoft: arm ? '183e6a47a44b978c5f85a6c548a7978f4bca767a3a2d91c9addb3883fc5ef1b2' : 'b5427bc4fe284de34f1fa20b1ee5677db8ef05e6209d8db0009a3d286b12b840',
  graalvm: arm ? 'cee1554b96f2b402d410161661e27d174a696a67cc360535e257a8f9bd6ac7b6' : '67ac85876b4402ce253bbce85debd1ac515c650530ef0ed2b64c7d754078e821',
}

archives.each do |distribution, sha256|
  java_vendor_install "#{distribution} test JDK" do
    full_version '21.0.7'
    vendor distribution
    zulu_build '21.42.19' if distribution == :zulu
    checksum sha256
    skip_alternatives true
  end
end

corretto_install '17' do
  full_version '17.0.12.7.1'
  checksum(arm ? '26f7e7a43d98f2092f43c639f2a928beeaadb0a38347728a950ab4c1e9fb1f3b' : 'c165a481b23be4138d24df70dddebd35a954f83d96f3a767c0ff4dd4e60f11aa')
  skip_alternatives true
end
