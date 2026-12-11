
@IsTest
private class PositionQueueableTest {

    // Helper method to create a Position
    private static Position__c createPosition(
        String positionName,
        Decimal openings,
        String status
    ) {
        Account employer = new Account(
            Name = 'Test Employer'
        );
        insert employer;

        Position__c position = new Position__c(
            Name = positionName,
            Employer__c = employer.Id,
            Openings__c = openings,
            Status__c = status
        );

        insert position;
        return position;
    }

    // Test 1: Openings decrease, but position remains Open
    @IsTest
    static void testReduceOpenings() {

        Position__c position =
            createPosition('Developer', 5, 'Open');

        Map<Id, Integer> hiringCount =
            new Map<Id, Integer>{
                position.Id => 2
            };

        Test.startTest();

        System.enqueueJob(
            new ReducePositionOpeningsJob(hiringCount)
        );

        Test.stopTest();

        Position__c updatedPosition = [
            SELECT Openings__c, Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            3,
            updatedPosition.Openings__c,
            'Two openings should be deducted from five.'
        );

        System.assertEquals(
            'Open',
            updatedPosition.Status__c,
            'Position should remain Open when openings are available.'
        );
    }

    // Test 2: Openings should never become negative
    @IsTest
    static void testOpeningsCannotBecomeNegative() {

        Position__c position =
            createPosition('Tester', 2, 'Open');

        Map<Id, Integer> hiringCount =
            new Map<Id, Integer>{
                position.Id => 5
            };

        Test.startTest();

        System.enqueueJob(
            new ReducePositionOpeningsJob(hiringCount)
        );

        Test.stopTest();

        Position__c updatedPosition = [
            SELECT Openings__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            0,
            updatedPosition.Openings__c,
            'Openings should not become negative.'
        );
    }

    // Test 3: Position becomes Filled when openings are zero
    @IsTest
    static void testMarkPositionFilled() {

        Position__c position =
            createPosition('Salesforce Developer', 0, 'Open');

        Test.startTest();

        System.enqueueJob(
            new MarkPositionFilledJob(
                new Set<Id>{ position.Id }
            )
        );

        Test.stopTest();

        Position__c updatedPosition = [
            SELECT Openings__c, Status__c
            FROM Position__c
            WHERE Id = :position.Id
        ];

        System.assertEquals(
            0,
            updatedPosition.Openings__c
        );

        System.assertEquals(
            'Filled',
            updatedPosition.Status__c,
            'Position should become Filled when openings are zero.'
        );
    }
}
