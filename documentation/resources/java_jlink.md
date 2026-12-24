# java_jlink

Build a smaller runtime from an installed modular JDK with `jlink`.
The default `:create` action links the requested path to a tested image.

```ruby
java_jlink '/opt/orders-runtime' do
  java_home '/opt/jdk-21'
  modules %w(java.base java.logging java.sql)
  strip_debug true
end
```

Install a full JDK with its module files before using the resource. The
default `java_home` follows the OpenJDK package path for `java_version`
(default `17`). The default module list contains `java.base`. Debug stripping
is off by default and may require an external tool such as `objcopy`.

Use an existing parent directory controlled by root. The destination must
be unused or a link managed by this resource. Images live in a sibling
directory with the suffix `.images`. Each combination of resolved JDK path,
JDK release data, modules and options gets a separate image. Chef runs
`java -version` before publishing a build. A build failure leaves the old
link in place. Restart applications separately to pick up the new runtime.
Retire unused images manually once no process relies on them.
