# java_flight_recorder

Configure a Java 11 or newer application to start a Flight Recorder session
on launch. Use a JVM with the `jdk.jfr` module. Protect the output directory
and give the service account write access. Recordings may contain sensitive
runtime information.

```ruby
java_flight_recorder '/etc/orders-jfr.args' do
  group 'orders'
  recording_file '/var/lib/orders/startup.jfr'
  recording_name 'startup'
  settings 'profile'
  duration '5m'
  max_size_mb 128
end
```

```shell
java @/etc/orders-jfr.args -jar orders.jar
```

The default `:create` action writes a root-owned launcher argument file with
mode `0640`. The group defaults to `root`. Use a separate `recording_file`
for each application instance. A later run can overwrite an earlier recording.

The session name defaults to `application`. Choose `default` or `profile`
for `settings`. Without a `duration`, recording continues until JVM exit.
The session retains up to `max_age` (default `1h`) and `max_size_mb`
(default 256) and dumps on exit. Use positive integers with a suffix of
`s`, `m`, `h` or `d` for time values.

The `:delete` action removes the argument file. It leaves saved recordings
and running JVMs alone. Update the launch command before restarting.
