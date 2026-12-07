
@isTest
private class ContactDomainPrimaryEmailTest {

    // Helper method to create Accounts
    private static List<Account> createAccounts(Integer count) {

        List<Account> accounts = new List<Account>();

        for(Integer i = 0; i < count; i++) {
            accounts.add(new Account(
                Name = 'Email Test Account ' + i
            ));
        }

        insert accounts;
        return accounts;
    }


    // TEST 1: Insert a primary Contact
    @isTest
    static void testPrimaryContactInsert() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Sharma',
            AccountId = acc.Id,
            Email = 'sharma@example.com',
            Is_Primary__c = true
        );

        Test.startTest();
        insert con;
        Test.stopTest();

        Account result = [
            SELECT Primary_Contact_Email__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            'sharma@example.com',
            result.Primary_Contact_Email__c,
            'Account primary email should match the inserted primary Contact email.'
        );
    }


    // TEST 2: Insert a non-primary Contact
    @isTest
    static void testNonPrimaryContactInsert() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Non Primary',
            AccountId = acc.Id,
            Email = 'normal@example.com',
            Is_Primary__c = false
        );

        Test.startTest();
        insert con;
        Test.stopTest();

        Account result = [
            SELECT Primary_Contact_Email__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            null,
            result.Primary_Contact_Email__c,
            'A non-primary Contact should not populate the Account primary email.'
        );
    }


    // TEST 3: Update primary Contact email
    @isTest
    static void testUpdatePrimaryContactEmail() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Sharma',
            AccountId = acc.Id,
            Email = 'old@example.com',
            Is_Primary__c = true
        );

        insert con;

        con.Email = 'new@example.com';

        Test.startTest();
        update con;
        Test.stopTest();

        Account result = [
            SELECT Primary_Contact_Email__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            'new@example.com',
            result.Primary_Contact_Email__c,
            'Account primary email should update when the primary Contact email changes.'
        );
    }


    // TEST 4: Remove primary status
    @isTest
    static void testRemovePrimaryStatus() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Sharma',
            AccountId = acc.Id,
            Email = 'sharma@example.com',
            Is_Primary__c = true
        );

        insert con;

        con.Is_Primary__c = false;

        Test.startTest();
        update con;
        Test.stopTest();

        Account result = [
            SELECT Primary_Contact_Email__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            null,
            result.Primary_Contact_Email__c,
            'Account primary email should become empty when primary status is removed.'
        );
    }


    // TEST 5: Delete primary Contact
    @isTest
    static void testDeletePrimaryContact() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Sharma',
            AccountId = acc.Id,
            Email = 'sharma@example.com',
            Is_Primary__c = true
        );

        insert con;

        Test.startTest();
        delete con;
        Test.stopTest();

        Account result = [
            SELECT Primary_Contact_Email__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            null,
            result.Primary_Contact_Email__c,
            'Account primary email should become empty after deleting its primary Contact.'
        );
    }


    // TEST 6: Move primary Contact to another Account
    @isTest
    static void testMovePrimaryContactToAnotherAccount() {

        List<Account> accounts = createAccounts(2);

        Account firstAccount = accounts[0];
        Account secondAccount = accounts[1];

        Contact con = new Contact(
            LastName = 'Sharma',
            AccountId = firstAccount.Id,
            Email = 'sharma@example.com',
            Is_Primary__c = true
        );

        insert con;

        // Move Contact to second Account
        con.AccountId = secondAccount.Id;

        Test.startTest();
        update con;
        Test.stopTest();

        Map<Id, Account> result = new Map<Id, Account>([
            SELECT Id, Primary_Contact_Email__c
            FROM Account
            WHERE Id IN :accounts
        ]);

        System.assertEquals(
            null,
            result.get(firstAccount.Id).Primary_Contact_Email__c,
            'Old Account primary email should be cleared after moving its primary Contact.'
        );

        System.assertEquals(
            'sharma@example.com',
            result.get(secondAccount.Id).Primary_Contact_Email__c,
            'New Account should receive the moved primary Contact email.'
        );
    }


    // TEST 7: Insert 200 primary Contacts
    @isTest
    static void testBulkInsert200PrimaryContacts() {

        List<Account> accounts = createAccounts(200);

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 200; i++) {

            contacts.add(new Contact(
                LastName = 'Bulk Contact ' + i,
                AccountId = accounts[i].Id,
                Email = 'contact' + i + '@example.com',
                Is_Primary__c = true
            ));
        }

        Test.startTest();
        insert contacts;
        Test.stopTest();

        Map<Id, Account> accountResults = new Map<Id, Account>([
            SELECT Id, Primary_Contact_Email__c
            FROM Account
            WHERE Id IN :accounts
        ]);

        for(Integer i = 0; i < 200; i++) {

            System.assertEquals(
                'contact' + i + '@example.com',
                accountResults.get(accounts[i].Id).Primary_Contact_Email__c,
                'Account ' + i + ' should have the correct primary Contact email.'
            );
        }
    }


    // TEST 8: Update 200 primary Contact emails
    @isTest
    static void testBulkUpdate200PrimaryContacts() {

        List<Account> accounts = createAccounts(200);

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 200; i++) {

            contacts.add(new Contact(
                LastName = 'Bulk Contact ' + i,
                AccountId = accounts[i].Id,
                Email = 'old' + i + '@example.com',
                Is_Primary__c = true
            ));
        }

        insert contacts;

        // Update all 200 emails
        for(Integer i = 0; i < 200; i++) {
            contacts[i].Email = 'updated' + i + '@example.com';
        }

        Test.startTest();
        update contacts;
        Test.stopTest();

        Map<Id, Account> accountResults = new Map<Id, Account>([
            SELECT Id, Primary_Contact_Email__c
            FROM Account
            WHERE Id IN :accounts
        ]);

        for(Integer i = 0; i < 200; i++) {

            System.assertEquals(
                'updated' + i + '@example.com',
                accountResults.get(accounts[i].Id).Primary_Contact_Email__c,
                'Account ' + i + ' should have the updated primary Contact email.'
            );
        }
    }
}
