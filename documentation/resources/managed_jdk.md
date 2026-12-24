# Side-by-side Java homes

Install a trusted local tar archive with one top-level directory on Linux.
Provide a SHA-256 from an independent source. The host needs tar. No network,
alternatives or profile changes are involved.

```ruby
java_archive 'jdk17-build1' do
  archive '/srv/releases/jdk17.tar.gz'
  checksum trusted_sha256
end

java_home_link '/opt/java/current' do
  java_home '/opt/java/jdk17-build1'
end

java_inventory '/opt/java/inventory.json'
```

Use a new installation name for every build. The archive resource stages and
checks the runtime before renaming it into place under `/opt/java`. Set
`root` to use another absolute, canonical directory. A managed installation
with the same digest can converge without the original archive.

Move the link to another installed build to switch or roll back. The link's
parent directory must exist. Use `action :delete` to remove only the link.

Inventory reads release files without executing Java. It checks each directory
in `roots` (default `/usr/lib/jvm` and `/opt/java`), direct children and the
cookbook's nested Corretto and OpenJDK installation directories. Each resolved
home appears once. It reports available version, runtime, architecture and
vendor metadata.

## Removing a retired installation

```ruby
java_archive 'jdk17-build1' do
  action :remove
end
```

Removal recursively deletes the named installation only if its marker matches
the path. A sibling link pointing to it blocks removal. Keep managed links
beside their targets. Check for external links, running processes and other
consumers before retiring a build. The resource cannot detect those users.
