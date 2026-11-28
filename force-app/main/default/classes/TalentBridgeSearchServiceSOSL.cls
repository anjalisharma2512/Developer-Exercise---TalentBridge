public with sharing class TalentBridgeSearchServiceSOSL {

    // Task 1: Search people by name
    public static List<List<SObject>> searchPeople(String searchName) {

        if (String.isBlank(searchName)) {
            return new List<List<SObject>>();
        }

        String searchTerm = searchName.trim();

        List<List<SObject>> results = [
            FIND :searchTerm IN NAME FIELDS
            RETURNING
                Consultant__c(
                    Id, Name, First_Name__c,
                    Last_Name__c, Gender__c
                ),
                Contact(
                    Id, FirstName, LastName, AccountId
                    WHERE AccountId != null
                )
            WITH USER_MODE
        ];

        return results;
    }

    // Task 2: Search only male people
    public static List<List<SObject>> searchMalePeople(String searchName) {

        if (String.isBlank(searchName)) {
            return new List<List<SObject>>();
        }

        String searchTerm = searchName.trim();

        List<List<SObject>> results = [
            FIND :searchTerm IN NAME FIELDS
            RETURNING
                Consultant__c(
                    Id, Name, First_Name__c,
                    Last_Name__c, Gender__c
                    WHERE Gender__c = 'Male'
                ),
                Contact(
                    Id, FirstName, LastName,
                    GenderIdentity, AccountId
                    WHERE GenderIdentity = 'Male'
                    AND AccountId != null
                )
            WITH USER_MODE
        ];

        return results;
    }

    // Task 3: Search positions in any fields
    public static List<Position__c> searchPositions(String keyword) {

        if (String.isBlank(keyword)) {
            return new List<Position__c>();
        }

        String searchTerm = keyword.trim();

        List<List<SObject>> results = [
            FIND :searchTerm IN ALL FIELDS
            RETURNING
                Position__c(
                    Id, Name, Description__c
                )
            WITH USER_MODE
        ];

        List<Position__c> positions = new List<Position__c>();

        for (SObject record : results[0]) {
            positions.add((Position__c) record);
        }

        return positions;
    }
}
