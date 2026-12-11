@IsTest
private class PostalCodeServiceTest {
    
    private class SuccessMock implements HttpCalloutMock {
        
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            
            response.setStatusCode(200);
            response.setHeader('Content-Type', 'application/json');
            
            response.setBody(
                '[{"Message":"Number of pincode(s) found:1",' +
                '"Status":"Success",' +
                '"PostOffice":[{' +
                '"Name":"Malviya Nagar",' +
                '"District":"Jaipur",' +
                '"State":"Rajasthan"' +
                '}]}]'
                );
            
            return response;
        }
    }
    
    private class ServerErrorMock implements HttpCalloutMock {
        
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            
            response.setStatusCode(500);
            response.setBody('Internal Server Error');
            
            return response;
        }
    }
    
    private class TimeoutMock implements HttpCalloutMock {
        
        public HttpResponse respond(HttpRequest request) {
            throw new CalloutException('Read timed out');
        }
    }
    
    
    @IsTest
    static void testPostalCodeLookupSuccess() {
        
        Test.setMock(
            HttpCalloutMock.class,
        new SuccessMock()
            );
        
        Test.startTest();
        
        PostalCodeService.PostalCodeResult result =
            PostalCodeService.lookup('302029');
        
        Test.stopTest();
        
        System.assertEquals('Jaipur', result.city);
        System.assertEquals('Rajasthan', result.state);
    }
    
    @IsTest
    static void testPostalCodeLookupServerError() {
        
        Test.setMock(
            HttpCalloutMock.class,
        new ServerErrorMock()
            );
        
        Boolean exceptionThrown = false;
        
        Test.startTest();
        
        try {
            PostalCodeService.lookup('302029');
        } catch (PostalCodeService.PostalCodeException e) {
            exceptionThrown = true;
            
            System.assert(
                e.getMessage().contains('HTTP error: 500'),
            'Expected HTTP 500 error message.'
                );
        }
        
        Test.stopTest();
        
        System.assertEquals(
            true,
        exceptionThrown,
        'Expected PostalCodeException for HTTP 500.'
            );
    }
    
    @IsTest
    static void testPostalCodeLookupTimeout() {
        
        Test.setMock(
            HttpCalloutMock.class,
        new TimeoutMock()
            );
        
        Boolean exceptionThrown = false;
        
        Test.startTest();
        
        try {
            PostalCodeService.lookup('302029');
        } catch (CalloutException e) {
            exceptionThrown = true;
            
            System.assert(
                e.getMessage().contains('Read timed out')
                );
        }
        
        Test.stopTest();
        
        System.assertEquals(
            true,
        exceptionThrown,
        'Expected timeout exception.'
            );
    }
    
    
    @IsTest
    static void testQueueableSuccess() {
        
        Test.setMock(
            HttpCalloutMock.class,
        new SuccessMock()
            );
        
        Test.startTest();
        
        Account acc = new Account(
            Name = 'Queueable Success Test',
        BillingPostalCode = '302029'
            );
        
        // Account trigger automatically enqueues the Queueable.
        insert acc;
        
        Test.stopTest();
        
        Account updatedAccount = [
        SELECT BillingCity, BillingState
        FROM Account
        WHERE Id = :acc.Id
    ];
        
        System.assertEquals('Jaipur', updatedAccount.BillingCity);
        System.assertEquals('Rajasthan', updatedAccount.BillingState);
    }
    
    
    @IsTest
    static void testQueueableTimeoutLogging() {
        
        Test.setMock(
            HttpCalloutMock.class,
        new TimeoutMock()
            );
        
        Test.startTest();
        
        Account acc = new Account(
            Name = 'Queueable Timeout Test',
        BillingPostalCode = '302029'
            );
        
        // Trigger automatically enqueues the Queueable.
        insert acc;
        
        Test.stopTest();
        
        List<Integration_Log__c> logs = [
        SELECT Status__c, Account__c, Error_Message__c
        FROM Integration_Log__c
        WHERE Account__c = :acc.Id
    ];
        
        System.assertEquals(1, logs.size());
        System.assertEquals('Failed', logs[0].Status__c);
        System.assertNotEquals(null, logs[0].Error_Message__c);
        
        // Account should still exist.
        Account savedAccount = [
        SELECT Id
        FROM Account
        WHERE Id = :acc.Id
    ];
        
        System.assertEquals(acc.Id, savedAccount.Id);
    }
    
    
    @IsTest
    static void testQueueableFailureLogging() {
        
        Test.setMock(
            HttpCalloutMock.class,
        new ServerErrorMock()
            );
        
        Test.startTest();
        
        Account acc = new Account(
            Name = 'Queueable Failure Test',
        BillingPostalCode = '000000'
            );
        
        insert acc;
        
        Test.stopTest();
        
        List<Integration_Log__c> logs = [
        SELECT Status__c, Postal_Code__c, Account__c,
               Error_Message__c
        FROM Integration_Log__c
        WHERE Account__c = :acc.Id
    ];
        
        System.assertEquals(1, logs.size());
        System.assertEquals('Failed', logs[0].Status__c);
        System.assertEquals('000000', logs[0].Postal_Code__c);
        System.assertEquals(acc.Id, logs[0].Account__c);
        System.assertNotEquals(null, logs[0].Error_Message__c);
        
        Account savedAccount = [
        SELECT Id
        FROM Account
        WHERE Id = :acc.Id
    ];
        
        System.assertNotEquals(null, savedAccount.Id);
    }
}