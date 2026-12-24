# java_keystore

Create or update an application truststore using the JDK's keytool. The `:create` action imports trusted X.509 certificates. Private keys and unrelated aliases are left alone. Use [java_certificate](certificate.md) to check or remove individual certificates.

## Named certificates

```ruby
java_keystore '/etc/orders/truststore.jks' do
  java_version '17'
  store_type 'JKS'
  keystore_passwd lazy { app_store_password }
  certificates lazy { { 'orders-root' => File.binread('/etc/orders/root.crt') } }
end
```

Supply one PEM or DER certificate per alias. The parent directory must exist. New stores are created with Unix mode `0600`. Manage application access separately. Existing stores retain their owner and permission bits. Keep the password in a secret provider. The example assumes your wrapper supplies `app_store_password`.

## PEM bundle

```ruby
java_keystore '/etc/orders/truststore.p12' do
  java_home '/opt/jdk-21'
  keystore_passwd lazy { app_store_password }
  bundle_file '/etc/orders/ca-bundle.pem'
  aliases %w(orders-root orders-intermediate)
  minimum_valid_days 30
end
```

Use `bundle_file` and `aliases` together in place of `certificates`. Provide one alias per PEM block, in file order. The bundle must contain only certificates and whitespace. Aliases are case-insensitive and accept letters, numbers, underscores, dots and hyphens.

The default format is `PKCS12`. Choose `JKS` explicitly for a new legacy store. The resource does not convert existing formats. `java_home` defaults to the platform OpenJDK installation for `java_version` (default `17`). Set `minimum_valid_days` to reject certificates that are not yet valid or expire within the specified interval. The default skips date checks.

All imports are verified together in a private staging directory before replacing the store. Invalid input or a keytool error leaves the original file in place. Avoid concurrent writers. Removing a certificate from the recipe leaves its alias in the store.
