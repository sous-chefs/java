# frozen_string_literal: true

provides :java_certificate
unified_mode true
include Java::Cookbook::CertificateHelpers
include Java::Cookbook::OpenJdkHelpers

property :cert_alias,
          String,
          regex: /\A[A-Za-z0-9_.-]+\z/,
          name_property: true,
          description: 'The alias of the certificate in the keystore. This defaults to the name of the resource'

property :java_version,
          String,
          default: '17',
          description: 'The major java version'

property :java_home,
          String,
          default: lazy { default_openjdk_pkg_java_home(java_version) },
          description: 'The java home directory'

property :cacerts,
          [true, false],
          default: true,
          description: 'Specify true for interacting with the Java installation cacerts file. (Java 9+)'

property :keystore_path,
          String,
          default: lazy { default_truststore_path(java_version, java_home) },
          description: 'Path to the keystore'

property :keystore_passwd,
          String,
          default: 'changeit',
          sensitive: true,
          description: 'Password to the keystore'

property :cert_data,
          String,
          description: 'The certificate data to install'

property :cert_file,
          String,
          description: 'Path to a certificate file to install'

property :ssl_endpoint,
          String,
          callbacks: {
            'must be a host:port endpoint' => lambda { |endpoint|
              endpoint.match?(/\A[A-Za-z0-9.-]+:\d+\z/)
            },
          },
          description: 'An SSL end-point from which to download the certificate'

property :starttls,
          String,
          equal_to: %w(smtp pop3 imap ftp xmpp xmpp-server irc postgres mysql lmtp nntp sieve ldap),
          description: 'A protocol specific STARTTLS argument to use when fetching from an ssl_endpoint'

property :file_cache_path,
          String,
          default: Chef::Config[:file_cache_path],
          description: 'Location to store certificate files'

property :minimum_valid_days, Integer, callbacks: { 'must be non-negative' => ->(days) { days >= 0 } },
                                       description: 'Require certificates to remain valid for at least this many days'

action :install do
  store = certificate_store
  pending = store.changes({ new_resource.cert_alias => new_resource.cert_data || fetch_certdata }, new_resource.minimum_valid_days)
  unless pending.empty?
    converge_by("install certificate #{new_resource.cert_alias}") { store.update(pending) }
  end
end

action :check do
  certificate_store.check(new_resource.cert_alias, new_resource.minimum_valid_days || 0)
end

action :remove do
  store = certificate_store
  if store.entries.key?(new_resource.cert_alias.downcase)
    converge_by("remove certificate #{new_resource.cert_alias}") { store.remove(new_resource.cert_alias) }
  end
  FileUtils.rm_f(::Dir.glob(::File.join(new_resource.file_cache_path, "#{new_resource.cert_alias}.cert.*")))
end

action_class do
  def certificate_store
    path = if new_resource.cacerts
             ::File.join(new_resource.java_home, 'lib', 'security', 'cacerts')
           else
             new_resource.keystore_path
           end
    Java::Cookbook::Truststore.new(new_resource.java_home, path, new_resource.keystore_passwd)
  end

  def fetch_certdata
    return IO.read(new_resource.cert_file) unless new_resource.cert_file.nil?

    certendpoint = new_resource.ssl_endpoint
    unless certendpoint.nil?
      host = certendpoint.split(':').first
      starttls = new_resource.starttls.nil? ? [] : ['-starttls', new_resource.starttls]
      cmd = Mixlib::ShellOut.new('openssl', 's_client', '-showcerts', '-servername', host, '-connect', certendpoint, *starttls, input: "QUIT\n", timeout: 30)
      cmd.run_command
      Chef::Log.debug(cmd.format_for_exception)

      raise "Error returned when attempting to retrieve certificate from remote endpoint #{certendpoint}: #{cmd.exitstatus}" unless cmd.exitstatus == 0

      certout = cmd.stdout[/-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----/m].to_s
      return certout unless certout.empty?
      raise "Unable to parse certificate from openssl query of #{certendpoint}."
    end

    raise 'At least one of cert_data, cert_file or ssl_endpoint attributes must be provided.'
  end
end
