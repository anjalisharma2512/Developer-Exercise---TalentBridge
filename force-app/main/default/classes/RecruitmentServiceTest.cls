@IsTest
private class RecruitmentServiceTest {

    @TestSetup
    static void setupData() {

        List<Account> employers = new List<Account>{
            new Account(Name = 'TV'),
            new Account(Name = 'Infosys')
        };
        insert employers;

        List<Consultant__c> consultants =
            new List<Consultant__c>();

        for (Integer i = 0; i < 200; i++) {
            consultants.add(new Consultant__c(
                First_Name__c = 'Test',
                Last_Name__c = 'Consultant' + i,
                Email__c = 'consultant' + i + '@example.com'
            ));
        }

        insert consultants;

        List<Hiring__c> hirings = new List<Hiring__c>();

        for (Integer i = 0; i < 200; i++) {

            Id employerId = i < 100
                ? employers[0].Id
                : employers[1].Id;

            hirings.add(new Hiring__c(
                Employer__c = employerId,
                Consultant__c = consultants[i].Id,
                Hire_Date__c = Date.today()
            ));
        }

        insert hirings;
    }

    // 1. Test names for one consultant
    @IsTest
    static void testGetConsultantNamesSingle() {

        Account employer = new Account(Name = 'Single Employer');
        insert employer;

        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'John',
            Last_Name__c = 'Smith',
            Email__c = 'john.single@example.com'
        );
        insert consultant;

        insert new Hiring__c(
            Employer__c = employer.Id,
            Consultant__c = consultant.Id,
            Hire_Date__c = Date.today()
        );

        Test.startTest();
        List<String> names =
            RecruitmentService.getConsultantNames(employer.Id);
        Test.stopTest();

        System.assertEquals(
            1, names.size(),
            'Expected exactly one consultant name'
        );

        System.assertEquals(
            'John Smith', names[0],
            'Consultant full name is incorrect'
        );
    }

    // 2. Test 200 consultants across two employers
    @IsTest
    static void testGetConsultantNamesBulk() {

        Account employer = [
            SELECT Id FROM Account
            WHERE Name = 'TV'
            LIMIT 1
        ];

        Test.startTest();
        List<String> names =
            RecruitmentService.getConsultantNames(employer.Id);
        Test.stopTest();

        System.assertEquals(
            100, names.size(),
            'TV should have exactly 100 consultants'
        );

        System.assert(
            names.contains('Test Consultant0'),
            'Expected consultant name was not returned'
        );
    }

    // 3. Null employer Id
    @IsTest
    static void testGetConsultantNamesNull() {

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            RecruitmentService.getConsultantNames(null);
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;

            System.assert(
                e.getMessage().contains('Invalid employer Id'),
                'Unexpected exception message for null employer Id'
            );
        }
        Test.stopTest();

        System.assert(
            exceptionThrown,
            'Expected exception for null employer Id'
        );
    }

    // 4. Wrong object Id
    @IsTest
    static void testGetConsultantNamesWrongId() {

        Consultant__c consultant = [
            SELECT Id FROM Consultant__c LIMIT 1
        ];

        Boolean exceptionThrown = false;

        try {
            RecruitmentService.getConsultantNames(consultant.Id);
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown,
            'Expected exception when Consultant Id is passed as employer'
        );
    }

    // 5. Employer exists but has no hirings
    @IsTest
    static void testGetConsultantNamesEmpty() {

        Account employer = new Account(Name = 'No Hires');
        insert employer;

        List<String> names =
            RecruitmentService.getConsultantNames(employer.Id);

        System.assertEquals(
            0, names.size(),
            'Employer without hirings should return an empty list'
        );
    }

    // 6. Main Map method with 200 records
    @IsTest
    static void testGetConsultantsByEmployerBulk() {

        Test.startTest();
        Map<Id, Set<Id>> result =
            RecruitmentService.getConsultantsByEmployer();
        Test.stopTest();

        System.assertEquals(
            2, result.size(),
            'Expected two employers in the Map'
        );

        Integer totalConsultants = 0;

        for (Id employerId : result.keySet()) {
            System.assertEquals(
                100, result.get(employerId).size(),
                'Each employer should have 100 consultants'
            );

            totalConsultants += result.get(employerId).size();
        }

        System.assertEquals(
            200, totalConsultants,
            'Expected 200 consultant associations in total'
        );
    }

    // 7. Main Map method when no hirings exist
    @IsTest
    static void testGetConsultantsByEmployerNoRecords() {

        delete [SELECT Id FROM Hiring__c];

        Boolean exceptionThrown = false;

        try {
            RecruitmentService.getConsultantsByEmployer();
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;

            System.assert(
                e.getMessage().contains('No hiring records found'),
                'Unexpected exception message for missing hirings'
            );
        }

        System.assert(
            exceptionThrown,
            'Expected exception when no Hiring records exist'
        );
    }

    // 8. Extra Map method with selected employer
    @IsTest
    static void testExtraMethodValidEmployer() {

        Account employer = [
            SELECT Id FROM Account
            WHERE Name = 'TV'
            LIMIT 1
        ];

        Test.startTest();
        Map<Id, Set<Id>> result =
            RecruitmentService.getConsultantsByEmployersExtra(
                new Set<Id>{employer.Id}
            );
        Test.stopTest();

        System.assertEquals(
            1, result.size(),
            'Expected only one selected employer'
        );

        System.assertEquals(
            100, result.get(employer.Id).size(),
            'Selected employer should have 100 consultants'
        );
    }

    // 9. Extra method with null input
    @IsTest
    static void testExtraMethodNull() {

        Boolean exceptionThrown = false;

        try {
            RecruitmentService.getConsultantsByEmployersExtra(null);
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown,
            'Expected exception for null employer Set'
        );
    }

    // 10. Extra method with empty Set
    @IsTest
    static void testExtraMethodEmptySet() {

        Boolean exceptionThrown = false;

        try {
            RecruitmentService.getConsultantsByEmployersExtra(
                new Set<Id>()
            );
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown,
            'Expected exception for empty employer Set'
        );
    }

    // 11. Extra method with wrong object type
    @IsTest
    static void testExtraMethodWrongId() {

        Consultant__c consultant = [
            SELECT Id FROM Consultant__c LIMIT 1
        ];

        Boolean exceptionThrown = false;

        try {
            RecruitmentService.getConsultantsByEmployersExtra(
                new Set<Id>{consultant.Id}
            );
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown,
            'Expected exception for non-Account Id'
        );
    }

    // 12. Extra method with no matching hirings
    @IsTest
    static void testExtraMethodNoHirings() {

        Account employer = new Account(Name = 'Empty Employer');
        insert employer;

        Boolean exceptionThrown = false;

        try {
            RecruitmentService.getConsultantsByEmployersExtra(
                new Set<Id>{employer.Id}
            );
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown,
            'Expected exception when selected employer has no hirings'
        );
    }

    // 13. Working days: normal and reversed
    @IsTest
    static void testWorkingDaysNormalAndReverse() {

        Date firstDate = Date.newInstance(2026, 11, 16);
        Date lastDate = Date.newInstance(2026, 11, 23);

        Test.startTest();
        Integer normal =
            RecruitmentService.countWorkingDays(
                firstDate, lastDate
            );

        Integer reversed =
            RecruitmentService.countWorkingDays(
                lastDate, firstDate
            );
        Test.stopTest();

        System.assertEquals(
            4, normal,
            'Expected four working days between the dates'
        );

        System.assertEquals(
            normal, reversed,
            'Reversing dates should not change the result'
        );
    }

    // 14. Same date and adjacent dates
    @IsTest
    static void testWorkingDaysEdgeCases() {

        Date monday = Date.newInstance(2026, 11, 16);
        Date tuesday = monday.addDays(1);

        System.assertEquals(
            0,
            RecruitmentService.countWorkingDays(monday, monday),
            'Same dates should return zero'
        );

        System.assertEquals(
            0,
            RecruitmentService.countWorkingDays(monday, tuesday),
            'Adjacent dates should return zero'
        );

        System.assertEquals(
            0,
            RecruitmentService.countWorkingDays(
                Date.newInstance(2026, 11, 20),
                Date.newInstance(2026, 11, 23)
            ),
            'Weekend-only interval should return zero'
        );
    }

    // 15. Null dates
    @IsTest
    static void testWorkingDaysNullDates() {

        Boolean exceptionThrown = false;

        try {
            RecruitmentService.countWorkingDays(
                null, Date.today()
            );
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown,
            'Expected exception when start date is null'
        );

        exceptionThrown = false;

        try {
            RecruitmentService.countWorkingDays(
                Date.today(), null
            );
        } catch (RecruitmentService.RecruitmentException e) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown,
            'Expected exception when end date is null'
        );
    }

    // 16. Long date range: 10 years
    @IsTest
    static void testWorkingDaysTenYears() {

        Date startDate = Date.newInstance(2020, 1, 1);
        Date endDate = Date.newInstance(2030, 1, 1);

        Test.startTest();
        Integer result =
            RecruitmentService.countWorkingDays(
                startDate, endDate
            );
        Test.stopTest();

        System.assert(
            result > 2500 && result < 2700,
            'Unexpected working-day count for ten-year range'
        );
    }

    // 17. Holiday on a weekday
    @IsTest
    static void testWorkingDaysWithHoliday() {

        insert new Holiday(
            Name = 'Test Thursday Holiday',
            ActivityDate = Date.newInstance(2026, 11, 19),
            IsAllDay = true
        );

        Test.startTest();
        Integer result =
            RecruitmentService.countWorkingDays(
                Date.newInstance(2026, 11, 16),
                Date.newInstance(2026, 11, 23)
            );
        Test.stopTest();

        System.assertEquals(
            3, result,
            'One weekday holiday should reduce four days to three'
        );
    }

    // 18. Holiday on a weekend
    @IsTest
    static void testWorkingDaysWeekendHoliday() {

        insert new Holiday(
            Name = 'Test Saturday Holiday',
            ActivityDate = Date.newInstance(2026, 11, 21),
            IsAllDay = true
        );

        Integer result =
            RecruitmentService.countWorkingDays(
                Date.newInstance(2026, 11, 16),
                Date.newInstance(2026, 11, 23)
            );

        System.assertEquals(
            4, result,
            'Weekend holiday must not reduce working days'
        );
    }

    // 19. Standard and custom object names
    @IsTest
    static void testListOrgObjects() {

        Test.startTest();
        Map<String, List<String>> result =
            RecruitmentService.listOrgObjects();
        Test.stopTest();

        System.assert(
            result.containsKey('Standard'),
            'Standard object category is missing'
        );

        System.assert(
            result.containsKey('Custom'),
            'Custom object category is missing'
        );

        System.assert(
            result.get('Standard').contains('account'),
            'Account should appear among standard objects'
        );

        System.assert(
            result.get('Custom').contains('consultant__c'),
            'Consultant__c should appear among custom objects'
        );

        List<String> sortedStandard =
            new List<String>(result.get('Standard'));
        sortedStandard.sort();

        System.assertEquals(
            sortedStandard,
            result.get('Standard'),
            'Standard objects are not sorted alphabetically'
        );

        List<String> sortedCustom =
            new List<String>(result.get('Custom'));
        sortedCustom.sort();

        System.assertEquals(
            sortedCustom,
            result.get('Custom'),
            'Custom objects are not sorted alphabetically'
        );
    }

    // 20. Cache reused within the same transaction
    @IsTest
    static void testObjectCache() {

        Test.startTest();

        Map<String, List<String>> firstResult =
            RecruitmentService.listOrgObjects();

        Map<String, List<String>> secondResult =
            RecruitmentService.listOrgObjects();

        Test.stopTest();

        System.assertEquals(
            firstResult,
            secondResult,
            'Repeated calls should return the same object lists'
        );
    }
}