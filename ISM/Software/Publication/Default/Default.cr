module ISM
    class Software
        module Publication
            module Default
                Bootstrap = "Component:Bootstrap"
                Init = "Component:Init"
                Stages = %w(CrossToolchain Chroot NativeToolchain)
                Stage = /\A    stage: (CrossToolchain|Chroot|NativeToolchain)\z/
                Reference = /\A    software: (@[\w.-]+:[\w.+-]+(?:\(Pass[1-9][0-9]*\))?)\z/
                Invalid = "Invalid publication declaration for %s"
                Services = "SERVICES"
                Service = /\A    name: ([a-zA-Z0-9][a-zA-Z0-9_.-]*)\n    stage: (Sysinit|Boot|Default)\n    activation: (Automatic|Manual)\n(?:    option: ([\w.-]+)\n)?    definitions:\n        Openrc: (Staged|(?:Work|Build)\/[a-zA-Z0-9][\w.-]*)\z/
                Registrations = "ServiceRegistrations"
                Level = /\A(?:sysinit|boot|default)\z/
                ServicePath = "/etc/init.d/"
                Levels = "/etc/runlevels/"
                Manager = "SERVICEMANAGER"
                Backend = "Openrc"
                NoticeLabel = ISM::Core::Colour::Default::Lavender
                NoticeCode = :light_green
                Notices = "NOTICES"
                Heading = "  Installation notices"
                Title = "    title: "
                Description = "    description: "
                Code = "    code:"
                Tags = /\[(group|module|path|software|command|component|warning)\]([^\[\]]+)\[\/\1\]/
                Control = /[[:cntrl:]\x{202a}-\x{202e}\x{2066}-\x{2069}]/
                CertificateProgram = "usr/sbin/make-ca"
                CertificateData = "certdata.txt"
                LocalCertificates = "etc/ssl/local"
                CertificateFiles = %w(etc/ssl/certdata.txt etc/pki/anchors.md5sums etc/pki/tls/certs/ca-bundle.crt etc/pki/tls/java/cacerts)
                NssFiles = %w(etc/pki/nssdb/cert9.db etc/pki/nssdb/key4.db etc/pki/nssdb/pkcs11.txt)
                Catalogues = "CATALOGUES"
                XmlKinds = %w(public delegatePublic delegateSystem delegateURI rewriteSystem rewriteURI)
                XmlFile = /\A\/etc\/xml\/[a-zA-Z0-9][\w.-]*\z/
                SgmlFile = /\A\/etc\/sgml\/[a-zA-Z0-9][\w.-]*\.cat\z/
                Schema = "/usr/share/glib-2.0/schemas"
                Theme = /\A\/usr\/share\/icons\/([a-zA-Z0-9][\w.+-]*)\//
                Info = /\A\/usr\/share\/info\/[\w+.-]+\.info(?:\.(?:gz|xz|bz2|zst))?\z/
                Modules = /\A\/(?:usr\/)?lib\/modules\/([\w.+-]+)\/.+\.ko(?:\.(?:gz|xz|zst))?\z/
                Executables = %w(/usr/bin /usr/sbin /bin /sbin)
                Environment = {"LC_ALL" => "C", "HOME" => "/root", "PATH" => Executables.join(":")}
                Chroot = %w(/usr/sbin/chroot /usr/bin/chroot /sbin/chroot)
                Maintenance = %w(pwconv grpconv ssh-keygen dbus-uuidgen alsactl rc-update xmlcatalog install-catalog depmod install-info gtk-update-icon-cache)
                Accounts = %w(pwconv grpconv)
                CacheTools = {
                    :desktop => ["update-desktop-database", "-q"],
                    :schemas => ["glib-compile-schemas", Schema],
                    :loaders => ["gdk-pixbuf-query-loaders", "--update-cache"],
                    :input => ["gtk-query-immodules-3.0", "--update-cache"],
                    :hardware => ["udevadm", "hwdb", "--update"],
                }
            end
        end
    end
end
