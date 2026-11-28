public without sharing class ContactDomainPrimaryContact {
    public static void managePrimaryContactsInsert(List<Contact> newContacts) {
        Set<Id> accountIds = new Set<Id>();

        //Step 1: Collect account Ids for new contacts that are primary
        for (Contact con : newContacts) {
            if(con.AccountId != null && con.Is_Primary__c == true) {
                accountIds.add(con.AccountId);
            }
        }

        if (accountIds.isEmpty()) {
            return;
        }

        //Step 2: Query existing primary contacts for those accounts
        List<Contact> primaryContacts = [
            SELECT Id, AccountId, Email
            FROM Contact
            WHERE AccountId IN :accountIds AND Is_Primary__c = true
        ];

        Set<Id> accountsWithPrimaryContacts = new Set<Id>();

        //Step 3: Store account Ids that already have a primary contact
        for(Contact con : primaryContacts) {
            accountsWithPrimaryContacts.add(con.AccountId);
        }

        //step 4: validate the incoming contacts
        for(Contact con : newContacts) {
            if(con.AccountId == null || !con.Is_Primary__c) {
                continue;
            }

            if(accountsWithPrimaryContacts.contains(con.AccountId)) {
                con.addError('This account already has a primary contact.');
            } else {
                accountsWithPrimaryContacts.add(con.AccountId);
            }
        }
    }

      //Method to update contacts
        public static void managePrimaryContactsUpdate(List<Contact> newContacts) {
            Set<Id> accountIds = new Set<Id>();
            Set<Id> contactIds = new Set<Id>();

            //Step 1: Collect account Ids for updated contacts that are primary
            for (Contact con : newContacts) {
                contactIds.add(con.Id);
                if(con.AccountId != null && con.Is_Primary__c == true) {
                    accountIds.add(con.AccountId);  
                }
            }

           if (accountIds.isEmpty()) {
               return;
            }

            //Step 2: Query existing primary contacts and exclude contacts that are being updated
            List<Contact> primaryContacts = [
                SELECT Id, AccountId, Email
                FROM Contact
                WHERE AccountId IN :accountIds AND Id NOT IN :contactIds AND Is_Primary__c = true
            ];

            Set<Id> accountsWithPrimaryContacts = new Set<Id>();

            //Step 3: Store account Ids that already have a primary contact
            for(Contact con : primaryContacts) {
                accountsWithPrimaryContacts.add(con.AccountId);
            }

            //step 4: validate the incoming contacts
            for(Contact con : newContacts) {
                if(con.AccountId == null || !con.Is_Primary__c) {
                    continue;   
                }

                if(accountsWithPrimaryContacts.contains(con.AccountId)) {
                    con.addError('This account already has a primary contact.');
                } else {
                    accountsWithPrimaryContacts.add(con.AccountId);
                }

            }
        }
}