//to retrive all the primary contact then user even can not access by without sharing
public without sharing class ContactDomainPrimaryEmail {
    public static void updatePrimaryContactEmail(List<Contact> newContacts, Map<Id, Contact> oldMap) {
        Set<Id> accountIdsToUpdate = new Set<Id>();

        // Identify Accounts that need to be updated.
        if(newContacts != null) {
          for (Contact con : newContacts) {
            if (con.AccountId != null && con.Is_Primary__c) {
                accountIdsToUpdate.add(con.AccountId);
            }
        }
    }

        if(oldMap != null) {
            for (Contact oldCon : oldMap.values()) {
                if (oldCon.AccountId != null && oldCon.Is_Primary__c) {
                    accountIdsToUpdate.add(oldCon.AccountId);
                }
            }
        }

        if (accountIdsToUpdate.isEmpty()) {
            return;
        }

        // Retrieve primary Contacts for the affected Accounts.
        List<Contact> primaryContacts = [
            SELECT Id, AccountId, Email
            FROM Contact
            WHERE AccountId IN :accountIdsToUpdate AND Is_Primary__c = true
        ];

        //map account Ids to their primary contact emails
        Map<Id, String> accountIdToPrimaryEmail = new Map<Id, String>();
        for (Contact primaryCon : primaryContacts) {
            accountIdToPrimaryEmail.put(primaryCon.AccountId, primaryCon.Email);
        }

        // Update the Account's primary contact email field.
        List<Account> accountsToUpdate = new List<Account>();
         for (Id accountId : accountIdsToUpdate) {

            Account acc = new Account(
                Id = accountId,
                Primary_Contact_Email__c =
                    accountIdToPrimaryEmail.get(accountId)
            );

            accountsToUpdate.add(acc);
        }

        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }


    }
}