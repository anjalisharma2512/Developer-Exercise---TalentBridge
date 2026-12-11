public with sharing class PostalCodeService {
    
    //stores the city and state returned by the API
    public class PostalCodeResult {
        public String city;
        public String state;
    }

    //exception for postal code lookup failures
    public class PostalCodeException extends Exception {}

    public static PostalCodeResult lookup(String postalCode) {
        //validate input

        if(String.isBlank(postalCode) || !Pattern.matches('\\d{6}', postalCode)){
            throw new PostalCodeException('Please provide a valid 6 digit pincode.');
        }

        //http request

        HttpRequest request = new HttpRequest();

        request.setEndpoint(
            'callout:PostalCode_API/pincode/' + 
            EncodingUtil.urlEncode(postalCode, 'UTF-8')
        );

        request.setMethod('GET');
        request.setTimeout(10000);

        //send http request
        Http http = new Http();
        HttpResponse response = http.send(request);

        //check responses
        if(response.getStatusCode() != 200) {
            throw new PostalCodeException(
                'Postal API returned HTTP error: ' + 
                response.getStatusCode()
            );
        }

        //parse JSON response
        List<Object> responseList = (List<Object>) JSON.deserializeUntyped(response.getBody());

        if(responseList == null || responseList.isEmpty()) {
            throw new PostalCodeException('Invalid response from postal API');
        }

        Map<String,Object> responseData = (Map<String,Object>) responseList[0];

        //check api level status
        if((String) responseData.get('Status') != 'Success') {
            throw new PostalCodeException('Postal Code not found');
        }

        //get post office array
        List<Object> postOffices = (List<Object>) responseData.get('PostOffice');

        if(postOffices == null || postOffices.isEmpty()){
            throw new PostalCodeEXception('No post office information found');
        }

        //extract first post office
        Map<String,Object> postOffice = (Map<String, Object>) postOffices[0];

        PostalCodeResult result = new PostalCOdeResult();

        result.city = (String) postOffice.get('District');
        result.state = (String) postOffice.get('State');

        return result;

    }
}