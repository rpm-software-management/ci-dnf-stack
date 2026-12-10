Feature: GPG signatures


@bz1915990
@bz1932079
@bz1932089
@bz1932090
Scenario: Refuse to install a package with broken gpg signature
  Given I use repository "dnf-ci-broken-rpm-signature" generated with exit code "2"
    And I configure repository "dnf-ci-broken-rpm-signature" with
        | key      | value                                                                                                                                                               |
        | gpgcheck | 1                                                                                                                                                                   |
        | gpgkey   | file://{context.dnf.fixturesdir}/gpgkeys/keys/dnf-ci-gpg/dnf-ci-gpg-public,file://{context.dnf.fixturesdir}/gpgkeys/keys/dnf-ci-gpg-subkey/dnf-ci-gpg-subkey-public |
    And I execute rpm with args "--import {context.dnf.fixturesdir}/gpgkeys/keys/dnf-ci-gpg/dnf-ci-gpg-public"
   When I execute microdnf with args "install setup"
   Then the exit code is 1
   # microdnf must not extract any files from the broken package
   Then file "/usr/share/doc/setup/README" does not exist


# Masterkey signed packages in repository dnf-ci-gpg: setup
# Subkey signed packages in repository dnf-ci-gpg: filesystem
# Signed with the key of dnf-ci-gpg-updates: basesystem in dnf-ci-gpg
# Unsigned packages in repository dnf-ci-gpg: flac
#
# rpm >= 6 enforces signatures by default (%_pkgverify_level all), so this needs
# libdnf to drop rpm's signature check for repos with gpgcheck=0. Do not add an
# /etc/rpm/macros.verify override here, it would hide exactly that.
Scenario: Install masterkey signed, unsigned and masterkey signed with unknown key packages from repo with gpgcheck=0 in repofile
  Given I use repository "dnf-ci-gpg" with configuration
        | key      | value                                                                      |
        | gpgcheck | 0                                                                          |
        | gpgkey   | file://{context.dnf.fixturesdir}/gpgkeys/keys/dnf-ci-gpg/dnf-ci-gpg-public |
   # install masterkey signed package
   When I execute microdnf with args "install setup"
   Then the exit code is 0
    And microdnf transaction is
        | Action        | Package                             |
        | install       | setup-0:2.12.1-1.fc29.noarch        |
   # install unsigned package
   When I execute microdnf with args "install flac"
   Then the exit code is 0
    And microdnf transaction is
        | Action        | Package                             |
        | install       | flac-0:1.3.2-8.fc29.x86_64          |
   # install master signed with unknown key package, with a subkey signed dependency
   When I execute microdnf with args "install basesystem"
   Then the exit code is 0
    And microdnf transaction is
        | Action        | Package                             |
        | install       | basesystem-0:11-6.fc29.noarch       |
        | install       | filesystem-0:3.9-2.fc29.x86_64      |


# broken-package has a bad payload digest. gpgcheck=0 must skip only rpm's
# signature check, the digests are still verified.
Scenario: Refuse to install package with incorrect checksum from repo with gpgcheck=0
  Given I use repository "dnf-ci-gpg" with configuration
        | key      | value |
        | gpgcheck | 0     |
   When I execute microdnf with args "install broken-package"
   Then the exit code is 1
    And stderr contains "package broken-package-0:0.2.4-1.fc29.noarch does not verify: Payload SHA256"
    And RPMDB Transaction is empty


Scenario: Refuse to install unsigned package from repository with gpgcheck=1
  Given I use repository "unsigned" with configuration
        | key      | value |
        | gpgcheck | 1     |
   When I execute microdnf with args "install glibc-1.0"
   Then the exit code is 1
    And stderr contains "package glibc-1.0-1.fc29.x86_64 cannot be verified and repo unsigned is GPG enabled"
