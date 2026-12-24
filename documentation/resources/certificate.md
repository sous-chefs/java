
# java_certificate

[back to resource list](https://github.com/sous-chefs/java#resources)

Java certificate simplifies adding certificates to a java keystore.
It can also populate the keystore with a certificate retrieved from a given SSL end-point.

On Windows, set `java_home` to the directory of an installed JDK.

## Actions

- `:install`: installs a certificate.
- `:remove`: removes a certificate.
- `:check` reads the installed certificate and fails for a missing, expired or not-yet-valid certificate.

Install and remove use keytool on a private copy in the same directory. Chef verifies the imported certificate before replacing the file. It preserves symlinks, ownership and Unix permission bits. Ensure the directory is writable and avoid concurrent keystore writers. Use a truststore for these actions. Key entries are protected from replacement and removal.

## Properties

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `java_home` | String | Platform-specific path for `java_version` | The java home directory |
| `java_version` | String | `17` | The java version |
| `cacerts` | Boolean | `true` | Use the JDK cacerts file at `java_home/lib/security/cacerts` |
| `keystore_path` | String | JDK cacerts | Existing keystore path when `cacerts false` |
| `minimum_valid_days` | Integer | Unset | Require the incoming certificate to be valid now and beyond this many days on install. The check action defaults to zero days. |
| `keystore_passwd` | String | `changeit` | Password to the keystore |
| `cert_alias` | String | | The alias of the certificate in the keystore. This defaults to the name of the resource |
| `cert_data` | String | | The certificate data to install |
| `cert_file` | String | | Path to a certificate file to install |
| `ssl_endpoint` | String | | An SSL end-point from which to download the certificate |
| `starttls` | String | | Control the TLS protocol handler when fetching a remote certificate from `ssl_endpoint` |

## Examples

```ruby
java_certificate 'java_certificate_ssl_endpoint' do
  ssl_endpoint 'google.com:443'
  java_version '17'
end
```

Check the installed certificate without contacting an endpoint.

```ruby
java_certificate 'internal-ca' do
  cacerts false
  keystore_path '/etc/myapp/truststore.p12'
  keystore_passwd lazy { app_store_password }
  minimum_valid_days 30
  action :check
end
```

For new application truststores or a bundle of certificates, see [java_keystore](keystore.md).
