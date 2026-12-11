@RestResource(urlMapping='/consultants/*')
global with sharing class ConsultantRestAPI {

    // GET: Find consultant using email
    @HttpGet
    global static Consultant__c getConsultant() {

        String email = RestContext.request.params.get('email');

        if (String.isBlank(email)) {
            RestContext.response.statusCode = 400;
            RestContext.response.responseBody =
                Blob.valueOf('{"error":"Email parameter is required."}');
            return null;
        }

        List<Consultant__c> consultants = [
            SELECT Id, First_Name__c, Last_Name__c,
                   Email__c, DOB__c, Gender__c, Education__c
            FROM Consultant__c
            WHERE Email__c = :email
            WITH USER_MODE
            LIMIT 1
        ];

        if (consultants.isEmpty()) {
            RestContext.response.statusCode = 404;
            RestContext.response.responseBody =
                Blob.valueOf('{"error":"Consultant not found."}');
            return null;
        }

        RestContext.response.statusCode = 200;
        return consultants[0];
    }


    // POST: Create a new consultant
    @HttpPost
    global static Consultant__c createConsultant() {

        try {
            String requestBody =
                RestContext.request.requestBody.toString();

            Consultant__c consultant =
                (Consultant__c) JSON.deserialize(
                    requestBody,
                    Consultant__c.class
                );

            if (String.isBlank(consultant.Last_Name__c) ||
                String.isBlank(consultant.Email__c)) {

                RestContext.response.statusCode = 400;
                RestContext.response.responseBody =
                    Blob.valueOf(
                        '{"error":"Last name and email are required."}'
                    );
                return null;
            }

            insert as user consultant;

            RestContext.response.statusCode = 201;
            return consultant;

        } catch (DmlException e) {

            RestContext.response.statusCode = 400;
            RestContext.response.responseBody =
                Blob.valueOf(
                    JSON.serialize(
                        new Map<String, String>{
                            'error' => e.getDmlMessage(0)
                        }
                    )
                );
            return null;

        } catch (Exception e) {

            RestContext.response.statusCode = 400;
            RestContext.response.responseBody =
                Blob.valueOf(
                    JSON.serialize(
                        new Map<String, String>{
                            'error' => 'Invalid request: ' + e.getMessage()
                        }
                    )
                );
            return null;
        }
    }
}