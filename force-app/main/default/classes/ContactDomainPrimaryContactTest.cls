
@isTest
private class ContactDomainPrimaryContactTest {

    // Helper method to create test Accounts
    private static List<Account> createAccounts(Integer count) {

        List<Account> accounts = new List<Account>();

        for(Integer i = 0; i < count; i++) {
            accounts.add(new Account(
                Name = 'Test Account ' + i
            ));
        }

        insert accounts;
        return accounts;
    }

    // Helper method to check duplicate error
    private static void assertDuplicateError(
        Database.SaveResult result,
        String context
    ) {
        System.assertEquals(
            false,
            result.isSuccess(),
            context + ': The duplicate primary Contact should fail.'
        );

        System.assert(
            result.getErrors().size() > 0,
            context + ': An error should be returned.'
        );

        System.assert(
            result.getErrors()[0].getMessage().contains(
                'This account already has a primary contact.'
            ),
            context + ': The expected duplicate error message was not returned.'
        );
    }


    // TEST 1: Insert one primary Contact
    @isTest
    static void testSinglePrimaryContactInsert() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Sharma',
            AccountId = acc.Id,
            Is_Primary__c = true,
            Email = 'sharma@example.com'
        );

        Test.startTest();
        insert con;
        Test.stopTest();

        Contact result = [
            SELECT Id, Is_Primary__c
            FROM Contact
            WHERE Id = :con.Id
        ];

        System.assertEquals(
            true,
            result.Is_Primary__c,
            'A single primary Contact should be inserted successfully.'
        );
    }


    // TEST 2: Insert a duplicate primary Contact
    @isTest
    static void testDuplicatePrimaryContactInsert() {

        Account acc = createAccounts(1)[0];

        Contact firstContact = new Contact(
            LastName = 'First',
            AccountId = acc.Id,
            Is_Primary__c = true
        );

        insert firstContact;

        Contact secondContact = new Contact(
            LastName = 'Second',
            AccountId = acc.Id,
            Is_Primary__c = true
        );

        Test.startTest();
        Database.SaveResult result =
            Database.insert(secondContact, false);
        Test.stopTest();

        assertDuplicateError(result, 'Duplicate insert');
    }


    // TEST 3: Insert 200 primary Contacts for 200 Accounts
    @isTest
    static void testBulkInsert200Contacts() {

        List<Account> accounts = createAccounts(200);

        List<Contact> contacts = new List<Contact>();

        for(Account acc : accounts) {

            contacts.add(new Contact(
                LastName = 'Bulk Contact',
                AccountId = acc.Id,
                Is_Primary__c = true
            ));
        }

        Test.startTest();
        Database.SaveResult[] results =
            Database.insert(contacts, false);
        Test.stopTest();

        Integer successCount = 0;

        for(Database.SaveResult result : results) {
            if(result.isSuccess()) {
                successCount++;
            }
        }

        System.assertEquals(
            200,
            successCount,
            'All 200 primary Contacts should be inserted for different Accounts.'
        );
    }


    // TEST 4: Insert 200 primary Contacts for the SAME Account
    @isTest
    static void testBulkDuplicatePrimaryContacts() {

        Account acc = createAccounts(1)[0];

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 200; i++) {

            contacts.add(new Contact(
                LastName = 'Bulk ' + i,
                AccountId = acc.Id,
                Is_Primary__c = true
            ));
        }

        Test.startTest();
        Database.SaveResult[] results =
            Database.insert(contacts, false);
        Test.stopTest();

        Integer successCount = 0;
        Integer failureCount = 0;

        for(Database.SaveResult result : results) {

            if(result.isSuccess()) {
                successCount++;
            } else {
                failureCount++;

                System.assert(
                    result.getErrors()[0].getMessage().contains(
                        'This account already has a primary contact.'
                    ),
                    'Every rejected Contact should have the duplicate primary error.'
                );
            }
        }

        System.assertEquals(
            1,
            successCount,
            'Only one primary Contact should be accepted.'
        );

        System.assertEquals(
            199,
            failureCount,
            'The other 199 primary Contacts should be rejected.'
        );
    }


    // TEST 5: Insert non-primary Contacts and Contact without Account
    @isTest
    static void testNonPrimaryAndNoAccountContacts() {

        Account acc = createAccounts(1)[0];

        List<Contact> contacts = new List<Contact>{

            new Contact(
                LastName = 'Non Primary 1',
                AccountId = acc.Id,
                Is_Primary__c = false
            ),

            new Contact(
                LastName = 'Non Primary 2',
                AccountId = acc.Id,
                Is_Primary__c = false
            ),

            new Contact(
                LastName = 'No Account',
                Is_Primary__c = true
            )
        };

        Test.startTest();
        insert contacts;
        Test.stopTest();

        System.assertEquals(
            3,
            [SELECT COUNT() FROM Contact WHERE Id IN :contacts],
            'All three Contacts should be inserted successfully.'
        );
    }


    // TEST 6: Update a non-primary Contact to primary
    @isTest
    static void testUpdateContactToPrimary() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Update Test',
            AccountId = acc.Id,
            Is_Primary__c = false
        );

        insert con;

        con.Is_Primary__c = true;

        Test.startTest();
        update con;
        Test.stopTest();

        Contact result = [
            SELECT Is_Primary__c
            FROM Contact
            WHERE Id = :con.Id
        ];

        System.assertEquals(
            true,
            result.Is_Primary__c,
            'Contact should become primary when no other primary exists.'
        );
    }


    // TEST 7: Update Contact to primary when another primary exists
    @isTest
    static void testUpdateDuplicatePrimaryContact() {

        Account acc = createAccounts(1)[0];

        Contact firstContact = new Contact(
            LastName = 'Primary',
            AccountId = acc.Id,
            Is_Primary__c = true
        );

        Contact secondContact = new Contact(
            LastName = 'Secondary',
            AccountId = acc.Id,
            Is_Primary__c = false
        );

        insert new List<Contact>{
            firstContact,
            secondContact
        };

        secondContact.Is_Primary__c = true;

        Test.startTest();
        Database.SaveResult result =
            Database.update(secondContact, false);
        Test.stopTest();

        assertDuplicateError(result, 'Duplicate update');
    }


    // TEST 8: Update 200 Contacts in bulk
    @isTest
    static void testBulkUpdate200Contacts() {

        List<Account> accounts = createAccounts(200);

        List<Contact> contacts = new List<Contact>();

        for(Account acc : accounts) {

            contacts.add(new Contact(
                LastName = 'Bulk Update',
                AccountId = acc.Id,
                Is_Primary__c = false
            ));
        }

        insert contacts;

        // Change all 200 Contacts to primary
        for(Contact con : contacts) {
            con.Is_Primary__c = true;
        }

        Test.startTest();
        Database.SaveResult[] results =
            Database.update(contacts, false);
        Test.stopTest();

        Integer successCount = 0;

        for(Database.SaveResult result : results) {
            if(result.isSuccess()) {
                successCount++;
            }
        }

        System.assertEquals(
            200,
            successCount,
            'All 200 Contacts should become primary for their respective Accounts.'
        );
    }


    // TEST 9: Two Contacts become primary in the same update
    @isTest
    static void testBulkDuplicatePrimaryUpdate() {

        Account acc = createAccounts(1)[0];

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 200; i++) {

            contacts.add(new Contact(
                LastName = 'Update ' + i,
                AccountId = acc.Id,
                Is_Primary__c = false
            ));
        }

        insert contacts;

        // Make all 200 Contacts primary
        for(Contact con : contacts) {
            con.Is_Primary__c = true;
        }

        Test.startTest();
        Database.SaveResult[] results =
            Database.update(contacts, false);
        Test.stopTest();

        Integer successCount = 0;
        Integer failureCount = 0;

        for(Database.SaveResult result : results) {

            if(result.isSuccess()) {
                successCount++;
            } else {
                failureCount++;
            }
        }

        System.assertEquals(
            1,
            successCount,
            'Only one Contact should become primary.'
        );

        System.assertEquals(
            199,
            failureCount,
            'The other 199 Contacts should fail because of duplicate primary status.'
        );
    }


    // TEST 10: Updating an existing primary Contact
    // without changing its primary status
    @isTest
    static void testUpdateExistingPrimaryContact() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Existing Primary',
            AccountId = acc.Id,
            Is_Primary__c = true
        );

        insert con;

        con.Email = 'updated@example.com';

        Test.startTest();
        update con;
        Test.stopTest();

        System.assertEquals(
            1,
            [
                SELECT COUNT()
                FROM Contact
                WHERE AccountId = :acc.Id
                AND Is_Primary__c = true
            ],
            'Updating an existing primary Contact should not create a duplicate error.'
        );
    }


    // TEST 11: Transfer primary status to another Contact
    @isTest
    static void testTransferPrimaryStatus() {

        Account acc = createAccounts(1)[0];

        Contact firstContact = new Contact(
            LastName = 'First',
            AccountId = acc.Id,
            Is_Primary__c = true
        );

        Contact secondContact = new Contact(
            LastName = 'Second',
            AccountId = acc.Id,
            Is_Primary__c = false
        );

        insert new List<Contact>{
            firstContact,
            secondContact
        };

        Test.startTest();

        // Remove primary status from first Contact
        firstContact.Is_Primary__c = false;
        update firstContact;

        // Assign primary status to second Contact
        secondContact.Is_Primary__c = true;
        update secondContact;

        Test.stopTest();

        List<Contact> primaryContacts = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :acc.Id
            AND Is_Primary__c = true
        ];

        System.assertEquals(
            1,
            primaryContacts.size(),
            'Exactly one primary Contact should exist after transferring primary status.'
        );

        System.assertEquals(
            secondContact.Id,
            primaryContacts[0].Id,
            'The second Contact should become the primary Contact.'
        );
    }
}
