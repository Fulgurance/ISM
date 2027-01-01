# Compile-time input only. Never consult a repository in the installed command.
require "digest/sha512"
require "json"

module ISM::Option::Version::Show::Identity

    module Default

        Root = File.expand_path(path: "../../../..", dir: __DIR__)
        Inputs = %w(Main.cr MainLibraries.cr CoreLibraries.cr ISM/**/*.cr LibC/**/*.cr LibCrypto/**/*.cr Exception/**/*.cr IO/**/*.cr)
        NoSearch = 1_u32
        Ignored = 1_u32 << 14
        Commit = 1
        Tags = "refs/tags/*"
        TagPrefix = "refs/tags/"
        BranchPrefix = "refs/heads/"
        Safe = /\A[[:ascii:]]+\z/
        Maximum = 255
    end

    @[Link("git2")]
    lib Git

        fun git_libgit2_init : Int32
        fun git_libgit2_shutdown : Int32
        fun git_repository_open_ext(repo : Void**, path : UInt8*, flags : UInt32, ceiling : Void*) : Int32
        fun git_repository_free(repo : Void*)
        fun git_repository_head(head : Void**, repo : Void*) : Int32
        fun git_reference_name(ref : Void*) : UInt8*
        fun git_reference_target(ref : Void*) : Void*
        fun git_reference_free(ref : Void*)
        fun git_oid_tostr_s(id : Void*) : UInt8*
        fun git_status_foreach(repo : Void*, callback : (UInt8*, UInt32, Void* -> Int32), payload : Void*) : Int32
        fun git_reference_iterator_glob_new(iterator : Void**, repo : Void*, pattern : UInt8*) : Int32
        fun git_reference_next(ref : Void**, iterator : Void*) : Int32
        fun git_reference_iterator_free(iterator : Void*)
        fun git_reference_peel(object : Void**, ref : Void*, kind : Int32) : Int32
        fun git_object_id(object : Void*) : Void*
        fun git_object_free(object : Void*)
    end

    private def self.label(reference, prefix)
        value = String.new(Git.git_reference_name(reference)).lchop(prefix)

        if value.bytesize <= Default::Maximum && value.matches?(Default::Safe) && !value.each_char.any?(&.control?)
            return value
        end

        ""
    rescue failure
        raise failure
    end

    private def self.snapshot(repo, revision)
        if Git.git_reference_iterator_glob_new(out iterator, repo, Default::Tags) != 0
            return ""
        end

        begin
            selected = ""

            while Git.git_reference_next(out reference, iterator) == 0
                begin
                    if Git.git_reference_peel(out object, reference, Default::Commit) == 0
                        begin
                            if String.new(Git.git_oid_tostr_s(Git.git_object_id(object))) == revision
                                name = label(reference: reference, prefix: Default::TagPrefix)

                                if !name.empty? && (selected.empty? || name < selected)
                                    selected = name
                                end
                            end
                        ensure
                            Git.git_object_free(object)
                        end
                    end
                ensure
                    Git.git_reference_free(reference)
                end
            end

            selected
        ensure
            Git.git_reference_iterator_free(iterator)
        end
    rescue failure
        raise failure
    end

    private def self.checkout(repo)
        if Git.git_repository_head(out head, repo) != 0
            return nil
        end

        begin
            branch = label(reference: head, prefix: Default::BranchPrefix)
            revision = String.new(Git.git_oid_tostr_s(Git.git_reference_target(head)))
            status = Git.git_status_foreach(repo, ->(_path : UInt8*, flags : UInt32, _payload : Void*) {
                flags == Default::Ignored ? 0 : 1
            }, nil)
            tag = status.zero? ? snapshot(repo: repo, revision: revision) : ""

            {branch, revision, tag, status}
        ensure
            Git.git_reference_free(head)
        end
    rescue failure
        raise failure
    end

    def self.repository
        if Git.git_libgit2_init < 1
            return nil
        end

        begin
            if Git.git_repository_open_ext(out repo, Default::Root, Default::NoSearch, nil) == 0
                begin
                    return checkout(repo: repo)
                ensure
                    Git.git_repository_free(repo)
                end
            end
        ensure
            Git.git_libgit2_shutdown
        end
    rescue failure
        raise failure
    end

    def self.fingerprint
        digest = Digest::SHA512.new
        paths = Dir.cd(Default::Root) { Dir.glob(Default::Inputs).sort }

        paths.each do |path|
            digest.update(path.to_json)
            File.open(filename: File.join(Default::Root, path)) do |input|
                digest.update(Digest::SHA512.new.update(input).final)
            end
        end

        digest.hexfinal
    rescue failure
        raise failure
    end
end

alias Identity = ISM::Option::Version::Show::Identity

metadata = Identity.repository || {"", "", "", -1}

puts({metadata, Identity.fingerprint}.inspect)
