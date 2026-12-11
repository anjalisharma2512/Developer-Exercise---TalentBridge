@IsTest
private class CloseOldPositionsBatchTest {
    
    @TestSetup
    static void setupTestData() {
        
        Account employer = new Account(
            Name = 'Test Employer'
            );
        insert employer;
        
        Position__c oldPosition = new Position__c(
            Name = 'Old Position',
        Employer__c = employer.Id,
        Openings__c = 2,
        Status__c = 'Open'
            );
        
        Position__c recentPosition = new Position__c(
            Name = 'Recent Position',
        Employer__c = employer.Id,
        Openings__c = 2,
        Status__c = 'Open'
            );
        
        Position__c noHiringPosition = new Position__c(
            Name = 'No Hiring Position',
        Employer__c = employer.Id,
        Openings__c = 3,
        Status__c = 'Open'
            );
        
        Position__c filledPosition = new Position__c(
            Name = 'Already Filled Position',
        Employer__c = employer.Id,
        Openings__c = 0,
        Status__c = 'Filled'
            );
        
        insert new List<Position__c>{
            oldPosition,
            recentPosition,
            noHiringPosition,
            filledPosition
        };
        
        // Create a Consultant record.
        // Add any additional mandatory Consultant__c fields from your org.
        Consultant__c consultant = new Consultant__c(
            Last_Name__c = 'Test Consultant'
            );
        insert consultant;
        
        Date todayDate = Date.today();
        
        List<Hiring__c> hirings = new List<Hiring__c>{
            new Hiring__c(
                Consultant__c = consultant.Id,
            Employer__c = employer.Id,
            Position__c = oldPosition.Id,
            Hire_Date__c = todayDate.addDays(-91)
                ),
            new Hiring__c(
                Consultant__c = consultant.Id,
            Employer__c = employer.Id,
            Position__c = recentPosition.Id,
            Hire_Date__c = todayDate.addDays(-30)
                )
        };
        
        insert hirings;
    }
    
    @IsTest
    static void testCloseOldPositionsBatch() {
        
        Test.startTest();
        
        Database.executeBatch(
            new CloseOldPositionsBatch(),
        100
            );
        
        Test.stopTest();
        
        Map<String, Position__c> positionsByName =
            new Map<String, Position__c>();
        
        for (Position__c position : [
            SELECT Name, Status__c
            FROM Position__c
        ]) {
            positionsByName.put(position.Name, position);
        }
        
        System.assertEquals(
            'Closed',
        positionsByName.get('Old Position').Status__c,
        'Position with an old hiring should be closed.'
            );
        
        System.assertEquals(
            'Open',
        positionsByName.get('Recent Position').Status__c,
        'Position with a recent hiring should remain open.'
            );
        
        System.assertEquals(
            'Closed',
        positionsByName.get('No Hiring Position').Status__c,
        'Position without a hiring should be closed.'
            );
        
        System.assertEquals(
            'Filled',
        positionsByName.get('Already Filled Position').Status__c,
        'A position that is already filled should remain filled.'
            );
    }
}