@IsTest
private class ConsultantRestAPITest {
    
    private static Consultant__c createTestConsultant() {
        
        Consultant__c consultant = new Consultant__c(
            First_Name__c = 'Rahul',
        Last_Name__c = 'Sharma',
        Email__c = 'rahul.test@example.com',
        DOB__c = Date.newInstance(2000, 5, 15),
        Gender__c = 'Male',
        Education__c = 'BTech'
            );
        
        insert consultant;
        
        return consultant;
    }
    
    
    @IsTest
    static void testGetConsultantSuccess() {
        
        // Arrange: Create test data
        Consultant__c consultant = createTestConsultant();
        
        // Prepare the REST request
        RestRequest request = new RestRequest();
        request.requestURI = '/services/apexrest/consultants';
        request.httpMethod = 'GET';
        request.addParameter('email', 'rahul.test@example.com');
        
        RestContext.request = request;
        RestContext.response = new RestResponse();
        
        // Act: Call the REST API
        Test.startTest();
        
        Consultant__c result =
            ConsultantRestAPI.getConsultant();
        
        Test.stopTest();
        
        // Assert: Verify the response
        System.assertEquals(
            200,
        RestContext.response.statusCode,
        'Expected HTTP status 200 when consultant is found.'
            );
        
        System.assertEquals(
            consultant.Id,
        result.Id,
        'The API should return the matching consultant.'
            );
        
        System.assertEquals(
            'rahul.test@example.com',
        result.Email__c,
        'The returned consultant email should match.'
            );
    }
    
    
    @IsTest
    static void testGetConsultantMissingEmail() {
        
        // Arrange: Prepare request without email
        RestRequest request = new RestRequest();
        request.requestURI = '/services/apexrest/consultants';
        request.httpMethod = 'GET';
        
        RestContext.request = request;
        RestContext.response = new RestResponse();
        
        // Act: Call the REST API
        Test.startTest();
        
        Consultant__c result =
            ConsultantRestAPI.getConsultant();
        
        Test.stopTest();
        
        // Assert: Verify error response
        System.assertEquals(
            400,
        RestContext.response.statusCode,
        'Expected HTTP 400 when email parameter is missing.'
            );
        
        System.assertEquals(
            null,
        result,
        'The API should not return a consultant when email is missing.'
            );
        
        System.assert(
            RestContext.response.responseBody.toString().contains(
            'Email parameter is required.'
            ),
        'Response should explain that the email parameter is required.'
            );
    }
    
    
    @IsTest
    static void testGetConsultantNotFound() {
        
        // Arrange: Prepare request with an email that does not exist
        RestRequest request = new RestRequest();
        request.requestURI = '/services/apexrest/consultants';
        request.httpMethod = 'GET';
        request.addParameter('email', 'unknown@example.com');
        
        RestContext.request = request;
        RestContext.response = new RestResponse();
        
        // Act: Call the REST API
        Test.startTest();
        
        Consultant__c result =
            ConsultantRestAPI.getConsultant();
        
        Test.stopTest();
        
        // Assert: Verify not-found response
        System.assertEquals(
            404,
        RestContext.response.statusCode,
        'Expected HTTP 404 when consultant does not exist.'
            );
        
        System.assertEquals(
            null,
        result,
        'The API should return null when no consultant is found.'
            );
        
        System.assert(
            RestContext.response.responseBody.toString().contains(
            'Consultant not found.'
            ),
        'Response should explain that the consultant was not found.'
            );
    }
    
    
    @IsTest
    static void testCreateConsultantSuccess() {
        
        // Arrange: Prepare the REST request
        RestRequest request = new RestRequest();
        request.requestURI = '/services/apexrest/consultants';
        request.httpMethod = 'POST';
        
        request.requestBody = Blob.valueOf(
            JSON.serialize(
        new Map<String, Object>{
            'First_Name__c' => 'Amit',
            'Last_Name__c' => 'Verma',
            'Email__c' => 'amit.test@example.com',
            'DOB__c' => '2000-06-15',
            'Gender__c' => 'Male',
            'Education__c' => 'BTech'
        }
        )
            );
        
        RestContext.request = request;
        RestContext.response = new RestResponse();
        
        // Act: Call the REST API
        Test.startTest();
        
        Consultant__c result =
            ConsultantRestAPI.createConsultant();
        
        Test.stopTest();
        
        // Assert: Verify response
        System.assertEquals(
            201,
        RestContext.response.statusCode,
        'Expected HTTP 201 when consultant is created.'
            );
        
        System.assertNotEquals(
            null,
        result.Id,
        'A Salesforce record ID should be returned.'
            );
        
        // Verify record was actually inserted
        Consultant__c savedConsultant = [
        SELECT Id, First_Name__c, Last_Name__c, Email__c
        FROM Consultant__c
        WHERE Email__c = 'amit.test@example.com'
        LIMIT 1
    ];
        
        System.assertEquals(
            result.Id,
        savedConsultant.Id,
        'The consultant should be saved successfully.'
            );
        
        System.assertEquals(
            'Amit',
        savedConsultant.First_Name__c,
        'First name should be saved correctly.'
            );
    }
    
    
    @IsTest
    static void testCreateConsultantMissingRequiredFields() {
        
        // Arrange: Prepare POST request without Last Name
        RestRequest request = new RestRequest();
        request.requestURI = '/services/apexrest/consultants';
        request.httpMethod = 'POST';
        
        request.requestBody = Blob.valueOf(
            JSON.serialize(
        new Map<String, Object>{
            'First_Name__c' => 'Test',
            'Email__c' => 'test.invalid@example.com'
        }
        )
            );
        
        RestContext.request = request;
        RestContext.response = new RestResponse();
        
        // Act: Call the REST API
        Test.startTest();
        
        Consultant__c result =
            ConsultantRestAPI.createConsultant();
        
        Test.stopTest();
        
        // Assert: Verify validation response
        System.assertEquals(
            400,
        RestContext.response.statusCode,
        'Expected HTTP 400 when Last Name is missing.'
            );
        
        System.assertEquals(
            null,
        result,
        'No consultant should be returned for invalid input.'
            );
        
        System.assert(
            RestContext.response.responseBody.toString().contains(
            'Last name and email are required.'
            ),
        'Response should explain which fields are required.'
            );
        
        // Verify that no record was inserted
        System.assertEquals(
            0,
        [SELECT COUNT() FROM Consultant__c
         WHERE Email__c = 'test.invalid@example.com'],
        'No consultant should be inserted when Last Name is missing.'
            );
    }
    
    @IsTest
static void testCreateConsultantMissingEmail() {

    RestRequest request = new RestRequest();
    request.requestURI = '/services/apexrest/consultants';
    request.httpMethod = 'POST';

    request.requestBody = Blob.valueOf(
        '{"Last_Name__c":"Sharma"}'
    );

    RestContext.request = request;
    RestContext.response = new RestResponse();

    Test.startTest();
    Consultant__c result = ConsultantRestAPI.createConsultant();
    Test.stopTest();

    System.assertEquals(400, RestContext.response.statusCode);
    System.assertEquals(null, result);
    System.assert(
        RestContext.response.responseBody.toString()
            .contains('Last name and email are required.')
    );
}
    
}