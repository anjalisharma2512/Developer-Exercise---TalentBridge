
@isTest
private class ContactDomainCountContactTest {

    // Helper method to create Accounts
    private static List<Account> createAccounts(Integer count) {

        List<Account> accounts = new List<Account>();

        for(Integer i = 0; i < count; i++) {
            accounts.add(new Account(
                Name = 'Count Test Account ' + i
            ));
        }

        insert accounts;
        return accounts;
    }


    // TEST 1: Insert one Contact
    @isTest
    static void testSingleContactInsert() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Sharma',
            AccountId = acc.Id
        );

        Test.startTest();
        insert con;
        Test.stopTest();

        Account result = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            1,
            result.Contact_Count__c,
            'Account Contact Count should be 1 after inserting one Contact.'
        );
    }


    // TEST 2: Insert multiple Contacts for one Account
    @isTest
    static void testMultipleContactInsert() {

        Account acc = createAccounts(1)[0];

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 5; i++) {

            contacts.add(new Contact(
                LastName = 'Contact ' + i,
                AccountId = acc.Id
            ));
        }

        Test.startTest();
        insert contacts;
        Test.stopTest();

        Account result = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            5,
            result.Contact_Count__c,
            'Account Contact Count should be 5 after inserting five Contacts.'
        );
    }


    // TEST 3: Bulk insert 200 Contacts
    @isTest
    static void testBulkInsert200Contacts() {

        List<Account> accounts = createAccounts(200);

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 200; i++) {

            contacts.add(new Contact(
                LastName = 'Bulk Contact ' + i,
                AccountId = accounts[i].Id
            ));
        }

        Test.startTest();
        insert contacts;
        Test.stopTest();

        Map<Id, Account> accountResults = new Map<Id, Account>([
            SELECT Id, Contact_Count__c
            FROM Account
            WHERE Id IN :accounts
        ]);

        for(Account acc : accounts) {

            System.assertEquals(
                1,
                accountResults.get(acc.Id).Contact_Count__c,
                'Each Account should have exactly one Contact after bulk insertion.'
            );
        }
    }


    // TEST 4: Update Contact without changing Account
    @isTest
    static void testUpdateContactSameAccount() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Before Update',
            AccountId = acc.Id
        );

        insert con;

        // Change only the Contact name
        con.LastName = 'After Update';

        Test.startTest();
        update con;
        Test.stopTest();

        Account result = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            1,
            result.Contact_Count__c,
            'Updating Contact details should not change the Account Contact Count.'
        );
    }


    // TEST 5: Move Contact from one Account to another
    @isTest
    static void testMoveContactToAnotherAccount() {

        List<Account> accounts = createAccounts(2);

        Account firstAccount = accounts[0];
        Account secondAccount = accounts[1];

        Contact con = new Contact(
            LastName = 'Moving Contact',
            AccountId = firstAccount.Id
        );

        insert con;

        // Move Contact to second Account
        con.AccountId = secondAccount.Id;

        Test.startTest();
        update con;
        Test.stopTest();

        Map<Id, Account> accountResults = new Map<Id, Account>([
            SELECT Id, Contact_Count__c
            FROM Account
            WHERE Id IN :accounts
        ]);

        System.assertEquals(
            0,
            accountResults.get(firstAccount.Id).Contact_Count__c,
            'Old Account count should decrease to zero after moving its Contact.'
        );

        System.assertEquals(
            1,
            accountResults.get(secondAccount.Id).Contact_Count__c,
            'New Account count should increase to one after receiving the Contact.'
        );
    }


    // TEST 6: Delete one Contact
    @isTest
    static void testDeleteContact() {

        Account acc = createAccounts(1)[0];

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 3; i++) {

            contacts.add(new Contact(
                LastName = 'Contact ' + i,
                AccountId = acc.Id
            ));
        }

        insert contacts;

        Test.startTest();
        delete contacts[0];
        Test.stopTest();

        Account result = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            2,
            result.Contact_Count__c,
            'Account Contact Count should decrease to 2 after deleting one Contact.'
        );
    }


    // TEST 7: Delete the last Contact
    @isTest
    static void testDeleteLastContact() {

        Account acc = createAccounts(1)[0];

        Contact con = new Contact(
            LastName = 'Last Contact',
            AccountId = acc.Id
        );

        insert con;

        Test.startTest();
        delete con;
        Test.stopTest();

        Account result = [
            SELECT Contact_Count__c
            FROM Account
            WHERE Id = :acc.Id
        ];

        System.assertEquals(
            0,
            result.Contact_Count__c,
            'Account Contact Count should become zero after deleting its last Contact.'
        );
    }


    // TEST 8: Bulk delete 200 Contacts
    @isTest
    static void testBulkDelete200Contacts() {

        List<Account> accounts = createAccounts(200);

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 200; i++) {

            contacts.add(new Contact(
                LastName = 'Bulk Contact ' + i,
                AccountId = accounts[i].Id
            ));
        }

        insert contacts;

        Test.startTest();
        delete contacts;
        Test.stopTest();

        Map<Id, Account> accountResults = new Map<Id, Account>([
            SELECT Id, Contact_Count__c
            FROM Account
            WHERE Id IN :accounts
        ]);

        for(Account acc : accounts) {

            System.assertEquals(
                0,
                accountResults.get(acc.Id).Contact_Count__c,
                'Account Contact Count should be zero after bulk deletion.'
            );
        }
    }


    // TEST 9: Insert Contact without Account
    @isTest
    static void testContactWithoutAccount() {

        Contact con = new Contact(
            LastName = 'No Account Contact'
        );

        Test.startTest();
        insert con;
        Test.stopTest();

        Contact result = [
            SELECT Id, AccountId
            FROM Contact
            WHERE Id = :con.Id
        ];

        System.assertEquals(
            null,
            result.AccountId,
            'Contact without an Account should be inserted successfully.'
        );
    }


    // TEST 10: Bulk update 200 Contacts by moving them
    @isTest
    static void testBulkUpdate200Contacts() {

        List<Account> oldAccounts = createAccounts(200);
        List<Account> newAccounts = createAccounts(200);

        List<Contact> contacts = new List<Contact>();

        for(Integer i = 0; i < 200; i++) {

            contacts.add(new Contact(
                LastName = 'Moving Contact ' + i,
                AccountId = oldAccounts[i].Id
            ));
        }

        insert contacts;

        // Move all 200 Contacts to different Accounts
        for(Integer i = 0; i < 200; i++) {
            contacts[i].AccountId = newAccounts[i].Id;
        }

        Test.startTest();
        update contacts;
        Test.stopTest();

        Map<Id, Account> oldResults = new Map<Id, Account>([
            SELECT Id, Contact_Count__c
            FROM Account
            WHERE Id IN :oldAccounts
        ]);

        Map<Id, Account> newResults = new Map<Id, Account>([
            SELECT Id, Contact_Count__c
            FROM Account
            WHERE Id IN :newAccounts
        ]);

        for(Integer i = 0; i < 200; i++) {

            System.assertEquals(
                0,
                oldResults.get(oldAccounts[i].Id).Contact_Count__c,
                'Old Account should have zero Contacts after bulk movement.'
            );

            System.assertEquals(
                1,
                newResults.get(newAccounts[i].Id).Contact_Count__c,
                'New Account should have one Contact after bulk movement.'
            );
        }
    }
}
