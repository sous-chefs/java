# java_vendor_install

Install a pinned Linux JDK from Azul Zulu Community Availability, Microsoft
Build of OpenJDK or Oracle GraalVM. The resource selects the Linux x64 or
AArch64 archive using the machine architecture. It uses the cookbook's
`openjdk_source_install` resource to install the verified archive.

Choose a release available for the target architecture and supply its lowercase
SHA-256 digest from the vendor. Use the vendor's current patch release in
production. These examples illustrate the release number format.

```ruby
java_vendor_install '21.0.7' do
  vendor :zulu
  zulu_build '21.42.19'
  checksum node.run_state.fetch('zulu_sha256')
end

java_vendor_install 'Microsoft build tools' do
  vendor :microsoft
  full_version '21.0.7'
  checksum node.run_state.fetch('microsoft_sha256')
  skip_alternatives true
end

java_vendor_install 'Native image toolchain' do
  vendor :graalvm
  full_version '21.0.7'
  checksum node.run_state.fetch('graalvm_sha256')
  skip_alternatives true
end
```

## Properties

| Property | Description |
| --- | --- |
| `vendor` | Required symbol. Choose `:zulu`, `:microsoft` or `:graalvm`. |
| `full_version` | Numeric Java release, defaults to the resource name. |
| `zulu_build` | Required for Zulu only. This is the separate three-part Azul distribution build. |
| `checksum` | Required on install. Use the SHA-256 for the exact archive and architecture. |
| `url` | Optional HTTPS mirror URL ending in `.tar.gz`. Archives must contain a single top-level JDK directory. |
| `install_root` | Parent of each versioned installation. Defaults to `/usr/lib/jvm`. |
| `java_home_owner`, `java_home_group`, `java_home_mode` | Defaults to root, the root group and `0755`. |
| `bin_cmds` | Defaults to `java javac jar javadoc keytool jlink`. |
| `skip_alternatives` | Set true to leave system alternatives alone. Defaults to false. |
| `default`, `reset_alternatives`, `alternatives_priority` | Linux alternatives settings, defaulting to true, true and 1. |

## Actions

The default action `:install` creates a separate directory per vendor and
version, such as `/usr/lib/jvm/microsoft-21.0.7` or
`/usr/lib/jvm/zulu-21.0.7-21.42.19`. Each release directory is immutable
once `bin/java` exists. A change to the version or Zulu build installs a new
directory alongside prior versions. The resource leaves the shell profile alone.

Use `:remove` to delete that version's installation and its alternatives.
Supply the same vendor, version, installation root, Zulu build and alternatives
settings as for installation. Removal does not need the checksum.

```ruby
java_vendor_install '21.0.7' do
  vendor :microsoft
  skip_alternatives true
  action :remove
end
```
