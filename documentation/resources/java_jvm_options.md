# java_jvm_options

Write an argument file for the Java 9 or newer launcher in an existing
directory. Use one complete option per array entry. The resource preserves
order, spaces, quotes and backslashes. Use trusted options and avoid secrets
in JVM arguments.

```ruby
java_jvm_options '/etc/orders.args' do
  options ['-Xms256m', '-Xmx1g', '-Dapp.name=Orders API']
  group 'orders'
end
```

Reference the file explicitly when starting the application.

```shell
java @/etc/orders.args -jar orders.jar
```

The default `:create` action writes a sensitive file owned by `root:root`
with mode `0640`. Set `owner`, `group` and `mode` to grant access to the
service account. Changes take effect on the next JVM launch. Use `:delete`
to remove the file after removing it from the launch command.
