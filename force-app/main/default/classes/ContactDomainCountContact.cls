public with sharing class ContactDomainCountContact {

    public static void updateContactCount(
        List<Contact> newContacts,
        Map<Id, Contact> oldMap
    ) {
        Set<Id> accountIdsToUpdate = new Set<Id>();

        // Step 1: Collect Account IDs from new Contacts
        if (newContacts != null) {
            for (Contact con : newContacts) {
                if (con.AccountId != null) {
                    accountIdsToUpdate.add(con.AccountId);
                }
            }
        }

        // Step 2: Collect Account IDs from old Contacts
        if (oldMap != null) {
            for (Contact oldCon : oldMap.values()) {
                if (oldCon.AccountId != null) {
                    accountIdsToUpdate.add(oldCon.AccountId);
                }
            }
        }

        if (accountIdsToUpdate.isEmpty()) {
            return;
        }

        // Step 3: Retrieve Contact Counts for affected Accounts
        List<AggregateResult> contactCounts = [
            SELECT AccountId, COUNT(Id) totalContacts
            FROM Contact
            WHERE AccountId IN :accountIdsToUpdate
            GROUP BY AccountId
        ];

        // Step 4: Map Account IDs to their Contact Counts
        Map<Id, Integer> accountIdToContactCount =
            new Map<Id, Integer>();

        for (AggregateResult result : contactCounts) {
            accountIdToContactCount.put(
                (Id) result.get('AccountId'),
                (Integer) result.get('totalContacts')
            );
        }

        // Step 5: Prepare Accounts for update
        List<Account> accountsToUpdate = new List<Account>();

        for (Id accountId : accountIdsToUpdate) {

            Account acc = new Account(
                Id = accountId,
                Contact_Count__c =
                    accountIdToContactCount.containsKey(accountId)
                    ? accountIdToContactCount.get(accountId)
                    : 0
            );

            accountsToUpdate.add(acc);
        }

        // Step 6: Update Accounts
        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }
}
