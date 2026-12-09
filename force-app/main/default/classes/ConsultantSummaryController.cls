public with sharing class ConsultantSummaryController {

    // Represents one available Field Set
    public class FieldSetOption {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String value { get; set; }

        public FieldSetOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    // Represents one field and its value
    public class SummaryFields {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String fieldName { get; set; }
        @AuraEnabled public String value { get; set; }

        public SummaryFields(
            String label,
        String fieldName,
        String value
        ) {
            this.label = label;
            this.fieldName = fieldName;
            this.value = value;
        }
    }

    // Retrieve all Field Sets from Consultant
    @AuraEnabled(cacheable=true)
    public static List<FieldSetOption> getFieldSetOptions() {

        List<FieldSetOption> options = new List<FieldSetOption>();

        Schema.SObjectType objectType =
            Consultant__c.SObjectType;

        Schema.DescribeSObjectResult objectDescribe =
            objectType.getDescribe();

        Map<String, Schema.FieldSet> fieldSets =
            objectDescribe.fieldSets.getMap();

        List<String> fieldSetNames =
            new List<String>(fieldSets.keySet());

        fieldSetNames.sort();

        for (String fieldSetName : fieldSetNames) {

            Schema.FieldSet fieldSet = fieldSets.get(fieldSetName);

            options.add(
                new FieldSetOption(
                fieldSet.getLabel(),
            fieldSetName
                )
                );
        }

        return options;
    }

    // Retrieve selected Field Set values for a Consultant
    @AuraEnabled(cacheable=true)
    public static List<SummaryFields> getConsultantSummary(
        Id consultantId,
    String fieldSetName
    ) {

        if (consultantId == null) {
            throw new AuraHandledException(
                'Consultant record ID is required.'
                );
        }

        if (String.isBlank(fieldSetName)) {
            throw new AuraHandledException(
                'Please select a field set.'
                );
        }

        Schema.SObjectType objectType =
            Consultant__c.SObjectType;

        Schema.DescribeSObjectResult objectDescribe =
            objectType.getDescribe();

        Map<String, Schema.FieldSet> fieldSets =
            objectDescribe.fieldSets.getMap();

        if (!fieldSets.containsKey(fieldSetName)) {
            throw new AuraHandledException(
                'The selected field set does not exist.'
                );
        }

        Schema.FieldSet selectedFieldSet =
            fieldSets.get(fieldSetName);

        List<Schema.FieldSetMember> members =
            selectedFieldSet.getFields();

        if (members.isEmpty()) {
            return new List<SummaryFields>();
        }

        List<String> fieldNames = new List<String>();

        for (Schema.FieldSetMember member : members) {
            fieldNames.add(member.getFieldPath());
        }

        // Build dynamic SOQL
        String query =
            'SELECT Id, ' +
            String.join(fieldNames, ', ') +
            ' FROM Consultant__c WHERE Id = :consultantId';

        try {

            Consultant__c consultant =
                (Consultant__c) Database.query(
                query,
            AccessLevel.USER_MODE
                );

            List<SummaryFields> results =
                new List<SummaryFields>();

            for (Schema.FieldSetMember member : members) {

                String fieldName = member.getFieldPath();

                Object fieldValue = consultant.get(fieldName);

                results.add(
                    new SummaryFields(
                    member.getLabel(),
                fieldName,
                fieldValue == null
                    ? ''
                    : String.valueOf(fieldValue)
                    )
                    );
            }

            return results;

        } catch (QueryException e) {

            throw new AuraHandledException(
                'Unable to retrieve consultant details. ' +
                'Please check your record and field permissions.'
                );
        }
    }
}