module ISM
    class AccountPlan
        module Default
            UserFields = %w(Name Uid Group Comment HomeDirectory Shell CreateHome System SupplementaryGroups)
            GroupFields = %w(Name Gid System)
            Name = /\A[a-z_][a-z0-9_-]{0,31}\z/
            Directory = "var/lib/ism-accounts"
        end
    end
end
