
@IsTest
private class HirePlatformEventTest {

    @IsTest
    static void testHiringCreatesHireHistory() {

        // 1. Create Employer
        Account employer = new Account(
            Name = 'Test Employer'
        );
        insert employer;

        // 2. Create Consultant
        Consultant__c consultant = new Consultant__c(
            Last_Name__c = 'Test Consultant'
        );
        insert consultant;

        // 3. Create Position
        Position__c position = new Position__c(
            Name = 'Salesforce Developer',
            Employer__c = employer.Id,
            Openings__c = 5,
            Status__c = 'Open'
        );
        insert position;

        // 4. Create Hiring record
        Hiring__c hiring = new Hiring__c(
            Consultant__c = consultant.Id,
            Employer__c = employer.Id,
            Position__c = position.Id,
            Hire_Date__c = Date.today()
        );

        Test.startTest();

        // This invokes HiringTrigger.
        // The trigger publishes the Platform Event.
        insert hiring;

        // Deliver the published Platform Event to its subscriber.
        Test.getEventBus().deliver();

        Test.stopTest();

        // 5. Verify that the subscriber created Hire History
        List<Hire_History__c> historyRecords = [
            SELECT Id,
                   Consultant__c,
                   Employer__c,
                   Position__c,
                   Hire_Date__c,
                   Hiring_Record_Id__c
            FROM Hire_History__c
            WHERE Hiring_Record_Id__c = :String.valueOf(hiring.Id)
        ];

        System.assertEquals(
            1,
            historyRecords.size(),
            'One Hire History record should be created.'
        );

        Hire_History__c history = historyRecords[0];

        System.assertEquals(
            consultant.Id,
            history.Consultant__c
        );

        System.assertEquals(
            employer.Id,
            history.Employer__c
        );

        System.assertEquals(
            position.Id,
            history.Position__c
        );

        System.assertEquals(
            Date.today(),
            history.Hire_Date__c
        );

        System.assertEquals(
            String.valueOf(hiring.Id),
            history.Hiring_Record_Id__c
        );
    }
}
