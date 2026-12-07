
@IsTest
private class EmployerSearchControllerTest {

    // Create 25 employers for pagination testing
    @TestSetup
    static void createTestData() {

        List<Account> employers = new List<Account>();

        for (Integer i = 1; i <= 25; i++) {
            employers.add(new Account(
                Name = 'Employer ' + i,
                BillingCity = 'Jaipur'
            ));
        }

        insert employers;
    }

    // Test the First page
    @IsTest
    static void testFirstPage() {

        EmployerSearchController.SearchRequest request =
            new EmployerSearchController.SearchRequest();

        request.navigation = 'FIRST';
        request.sortBy = 'Name';
        request.sortDirection = 'ASC';

        Test.startTest();

        EmployerSearchController.SearchResponse response =
            EmployerSearchController.searchEmployers(request);

        Test.stopTest();

        System.assertEquals(25, response.totalRecords);
        System.assertEquals(3, response.totalPages);
        System.assertEquals(10, response.employers.size());
        System.assertEquals(false, response.hasPrevious);
        System.assertEquals(true, response.hasNext);
        System.assertNotEquals(null, response.lastCursorId);
    }

    // Test Next page
    @IsTest
    static void testNextPage() {

        EmployerSearchController.SearchRequest firstRequest =
            new EmployerSearchController.SearchRequest();

        firstRequest.navigation = 'FIRST';
        firstRequest.sortBy = 'Name';
        firstRequest.sortDirection = 'ASC';

        EmployerSearchController.SearchResponse firstResponse =
            EmployerSearchController.searchEmployers(firstRequest);

        EmployerSearchController.SearchRequest nextRequest =
            new EmployerSearchController.SearchRequest();

        nextRequest.navigation = 'NEXT';
        nextRequest.sortBy = 'Name';
        nextRequest.sortDirection = 'ASC';

        nextRequest.cursorValue = firstResponse.lastCursorValue;
        nextRequest.cursorId = firstResponse.lastCursorId;

        Test.startTest();

        EmployerSearchController.SearchResponse nextResponse =
            EmployerSearchController.searchEmployers(nextRequest);

        Test.stopTest();

        System.assertEquals(10, nextResponse.employers.size());
        System.assertEquals(true, nextResponse.hasPrevious);
        System.assertEquals(true, nextResponse.hasNext);
    }

    // Test Previous page
    @IsTest
    static void testPreviousPage() {

        EmployerSearchController.SearchRequest firstRequest =
            new EmployerSearchController.SearchRequest();

        firstRequest.navigation = 'FIRST';
        firstRequest.sortBy = 'Name';
        firstRequest.sortDirection = 'ASC';

        EmployerSearchController.SearchResponse firstResponse =
            EmployerSearchController.searchEmployers(firstRequest);

        EmployerSearchController.SearchRequest nextRequest =
            new EmployerSearchController.SearchRequest();

        nextRequest.navigation = 'NEXT';
        nextRequest.sortBy = 'Name';
        nextRequest.sortDirection = 'ASC';
        nextRequest.cursorValue = firstResponse.lastCursorValue;
        nextRequest.cursorId = firstResponse.lastCursorId;

        EmployerSearchController.SearchResponse nextResponse =
            EmployerSearchController.searchEmployers(nextRequest);

        EmployerSearchController.SearchRequest previousRequest =
            new EmployerSearchController.SearchRequest();

        previousRequest.navigation = 'PREVIOUS';
        previousRequest.sortBy = 'Name';
        previousRequest.sortDirection = 'ASC';
        previousRequest.cursorValue = nextResponse.firstCursorValue;
        previousRequest.cursorId = nextResponse.firstCursorId;

        Test.startTest();

        EmployerSearchController.SearchResponse previousResponse =
            EmployerSearchController.searchEmployers(previousRequest);

        Test.stopTest();

        System.assertEquals(10, previousResponse.employers.size());
        System.assertEquals(
            firstResponse.employers[0].Id,
            previousResponse.employers[0].Id
        );
    }

    // Test Last page
    @IsTest
    static void testLastPage() {

        EmployerSearchController.SearchRequest request =
            new EmployerSearchController.SearchRequest();

        request.navigation = 'LAST';
        request.sortBy = 'Name';
        request.sortDirection = 'ASC';

        Test.startTest();

        EmployerSearchController.SearchResponse response =
            EmployerSearchController.searchEmployers(request);

        Test.stopTest();

        System.assertEquals(5, response.employers.size());
        System.assertEquals(false, response.hasNext);
        System.assertEquals(true, response.hasPrevious);
    }
}
