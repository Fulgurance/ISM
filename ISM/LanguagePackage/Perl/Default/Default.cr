module ISM
    abstract class LanguagePackage < ISM::Software
        class Perl < LanguagePackage
            module Default
                Install = "DESTDIR=%s install"
            end
        end
    end
end
