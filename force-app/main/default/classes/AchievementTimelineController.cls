
public with sharing class AchievementTimelineController {

    // Stores information about one field in a field set
    public class FieldInfo {
        @AuraEnabled public String fieldPath { get; set; }
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String type { get; set; }
        @AuraEnabled public String helpText { get; set; }
    }

    // Generic wrapper for Achievement and Feedback records
    public class TimelineRow {
        @AuraEnabled public Id recordId { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String achievementDate { get; set; }

        @AuraEnabled public Map<String, Object> headerValues { get; set; }
        @AuraEnabled public Map<String, Object> scoreValues { get; set; }
        @AuraEnabled public Map<String, Object> detailsValues { get; set; }

        @AuraEnabled public Integer achievementCount { get; set; }
        @AuraEnabled public Map<String, Object> ratingValues { get; set; }
    }

    // Stores yearly averages for Employer Feedback
    public class YearAverage {
        @AuraEnabled public String year { get; set; }
        @AuraEnabled public Decimal technicalSkillAverage { get; set; }
        @AuraEnabled public Decimal communicationAverage { get; set; }
        @AuraEnabled public Decimal teamworkAverage { get; set; }
        @AuraEnabled public Decimal clientImpactAverage { get; set; }
        @AuraEnabled public Decimal overallAverage { get; set; }
    }

    // Complete response returned to the LWC
    public class TimelineResponse {
        @AuraEnabled public List<FieldInfo> headerFields { get; set; }
        @AuraEnabled public List<FieldInfo> scoreFields { get; set; }
        @AuraEnabled public List<FieldInfo> detailsFields { get; set; }

        @AuraEnabled public List<TimelineRow> achievements { get; set; }
        @AuraEnabled public List<YearAverage> yearAverages { get; set; }
    }

    // Main method called by the LWC
    @AuraEnabled(cacheable=true)
    public static TimelineResponse getTimelineData(
        Id consultantId,
        Boolean newestFirst,
        String objectName,
        String recordTypeName,
        String dateField,
        String consultantField,
        String fieldSetName,
        String headerFieldSetName,
        String scoresFieldSetName,
        String detailsFieldSetName,
        String employerHeaderFieldSetName,
        String employerCommentsFieldSetName
    ) {

        // 1. Validate required parameters
        if (consultantId == null) {
            throw new AuraHandledException(
                'Consultant Id is required.'
            );
        }

        if (
            String.isBlank(objectName) ||
            String.isBlank(dateField) ||
            String.isBlank(consultantField)
        ) {
            throw new AuraHandledException(
                'Object, date field and consultant field are required.'
            );
        }

        // 2. Get the configured object dynamically
        Schema.SObjectType objectType =
            Schema.getGlobalDescribe().get(objectName);

        if (objectType == null) {
            throw new AuraHandledException(
                'Invalid object: ' + objectName
            );
        }

        Schema.DescribeSObjectResult objectDescribe =
            objectType.getDescribe();

        if (!objectDescribe.isAccessible()) {
            throw new AuraHandledException(
                'You do not have permission to view this object.'
            );
        }

        Map<String, Schema.SObjectField> fieldMap =
            objectDescribe.fields.getMap();

        // 3. Validate consultant and date fields
        if (
            !fieldMap.containsKey(consultantField) ||
            !fieldMap.containsKey(dateField) ||
            !fieldMap.containsKey('Name')
        ) {
            throw new AuraHandledException(
                'Invalid consultant, date or Name field.'
            );
        }

        Schema.DescribeFieldResult consultantDescribe =
            fieldMap.get(consultantField).getDescribe();

        Schema.DescribeFieldResult dateDescribe =
            fieldMap.get(dateField).getDescribe();

        if (
            !consultantDescribe.isAccessible() ||
            !dateDescribe.isAccessible() ||
            !fieldMap.get('Name').getDescribe().isAccessible()
        ) {
            throw new AuraHandledException(
                'You do not have access to the required fields.'
            );
        }

        // Consultant field must reference Consultant__c
        if (
            consultantDescribe.getType() !=
            Schema.DisplayType.Reference
        ) {
            throw new AuraHandledException(
                'Consultant field must be a lookup or master-detail field.'
            );
        }

        Boolean referencesConsultant = false;

        for (
            Schema.SObjectType referenceType :
            consultantDescribe.getReferenceTo()
        ) {
            if (
                referenceType.getDescribe().getName() ==
                'Consultant__c'
            ) {
                referencesConsultant = true;
                break;
            }
        }

        if (!referencesConsultant) {
            throw new AuraHandledException(
                'The configured relationship must reference Consultant__c.'
            );
        }

        Schema.DisplayType dateType = dateDescribe.getType();

        if (
            dateType != Schema.DisplayType.Date &&
            dateType != Schema.DisplayType.DateTime
        ) {
            throw new AuraHandledException(
                'The configured date field must be a Date or Date/Time field.'
            );
        }

        // 4. Prepare response
        TimelineResponse response = new TimelineResponse();

        response.headerFields = new List<FieldInfo>();
        response.scoreFields = new List<FieldInfo>();
        response.detailsFields = new List<FieldInfo>();

        response.achievements = new List<TimelineRow>();
        response.yearAverages = new List<YearAverage>();

        Set<String> selectedFields = new Set<String>{
            'Id',
            'Name',
            consultantField,
            dateField
        };

        // 5. Determine which field sets to retrieve
        Boolean isAchievement =
            objectName == 'Achievement__c';

        Boolean isEmployerFeedback =
            objectName == 'Review_Feedback__c' &&
            recordTypeName == 'Employer_Feedback';

        // Validate and select Employer Feedback rating fields
        List<String> ratingFields = new List<String>{
            'Technical_Skill_Rating__c',
            'Communication_Rating__c',
            'Teamwork_Rating__c',
            'Client_Impact_Rating__c',
            'Overall_Rating__c'
        };

        if (isEmployerFeedback) {

            for (String ratingField : ratingFields) {

                if (!fieldMap.containsKey(ratingField)) {
                    throw new AuraHandledException(
                        'Rating field not found: ' + ratingField
                    );
                }

                if (
                    !fieldMap.get(ratingField)
                        .getDescribe().isAccessible()
                ) {
                    throw new AuraHandledException(
                        'You do not have access to rating field: ' +
                        ratingField
                    );
                }

                selectedFields.add(ratingField);
            }
        }

        // 6. Retrieve the appropriate field sets
        if (isAchievement) {

            response.headerFields = getFieldSetFields(
                objectName,
                headerFieldSetName
            );

            response.scoreFields = getFieldSetFields(
                objectName,
                scoresFieldSetName
            );

            response.detailsFields = getFieldSetFields(
                objectName,
                detailsFieldSetName
            );

        } else if (isEmployerFeedback) {

            response.headerFields = getFieldSetFields(
                objectName,
                employerHeaderFieldSetName
            );

            response.detailsFields = getFieldSetFields(
                objectName,
                employerCommentsFieldSetName
            );

        } else {

            // Generic Self Review configuration
            response.headerFields = getFieldSetFields(
                objectName,
                fieldSetName
            );
        }

        // 7. Add field-set fields to the query
        addFieldPaths(response.headerFields, selectedFields);
        addFieldPaths(response.scoreFields, selectedFields);
        addFieldPaths(response.detailsFields, selectedFields);

        // 8. Build dynamic SOQL
        String sortOrder =
            newestFirst == false ? 'ASC' : 'DESC';

        String query =
            'SELECT ' +
            String.join(
                new List<String>(selectedFields),
                ','
            ) +
            ' FROM ' + objectName +
            ' WHERE ' + consultantField + ' = :consultantId';

        Map<String, Object> bindValues =
            new Map<String, Object>{
                'consultantId' => consultantId
            };

        // Filter by record type when configured
        if (!String.isBlank(recordTypeName)) {

            query +=
                ' AND RecordType.DeveloperName = :recordTypeName';

            bindValues.put(
                'recordTypeName',
                recordTypeName
            );
        }

        query +=
            ' ORDER BY ' + dateField + ' ' + sortOrder;

        // 9. Execute query in user mode
        List<SObject> records = Database.queryWithBinds(
            query,
            bindValues,
            AccessLevel.USER_MODE
        );

        // Store yearly rating totals and counts
        Map<String, Map<String, Decimal>> yearlyTotals =
            new Map<String, Map<String, Decimal>>();

        Map<String, Map<String, Integer>> yearlyCounts =
            new Map<String, Map<String, Integer>>();

        // 10. Convert records into generic wrapper objects
        for (SObject record : records) {

            TimelineRow row = new TimelineRow();

            row.recordId = (Id) record.get('Id');
            row.name = (String) record.get('Name');

            Object dateValue = record.get(dateField);

            row.achievementDate = dateValue == null
                ? null
                : String.valueOf(dateValue);

            // Calculate yearly rating totals for Employer Feedback
            if (
                isEmployerFeedback &&
                row.achievementDate != null
            ) {

                String year =
                    row.achievementDate.substring(0, 4);

                if (!yearlyTotals.containsKey(year)) {

                    yearlyTotals.put(
                        year,
                        new Map<String, Decimal>()
                    );

                    yearlyCounts.put(
                        year,
                        new Map<String, Integer>()
                    );

                    for (String ratingField : ratingFields) {

                        yearlyTotals.get(year).put(
                            ratingField,
                            0
                        );

                        yearlyCounts.get(year).put(
                            ratingField,
                            0
                        );
                    }
                }

                // Add non-null ratings to yearly totals
                for (String ratingField : ratingFields) {

                    Object ratingValue =
                        record.get(ratingField);

                    if (ratingValue != null) {

                        Decimal rating = Decimal.valueOf(
                            String.valueOf(ratingValue)
                        );

                        yearlyTotals.get(year).put(
                            ratingField,
                            yearlyTotals.get(year).get(ratingField) +
                            rating
                        );

                        yearlyCounts.get(year).put(
                            ratingField,
                            yearlyCounts.get(year).get(ratingField) + 1
                        );
                    }
                }
            }

            // Retrieve field-set values
            row.headerValues = getFieldValues(
                record,
                response.headerFields
            );

            row.scoreValues = getFieldValues(
                record,
                response.scoreFields
            );

            row.detailsValues = getFieldValues(
                record,
                response.detailsFields
            );

            // Store the four individual ratings
            if (isEmployerFeedback) {

                row.ratingValues = new Map<String, Object>();

                row.ratingValues.put(
                    'Technical_Skill_Rating__c',
                    record.get('Technical_Skill_Rating__c')
                );

                row.ratingValues.put(
                    'Communication_Rating__c',
                    record.get('Communication_Rating__c')
                );

                row.ratingValues.put(
                    'Teamwork_Rating__c',
                    record.get('Teamwork_Rating__c')
                );

                row.ratingValues.put(
                    'Client_Impact_Rating__c',
                    record.get('Client_Impact_Rating__c')
                );
            }

            response.achievements.add(row);
        }

        // 11. Calculate Achievement counts for Employer Feedback
        if (
            isEmployerFeedback &&
            !response.achievements.isEmpty()
        ) {

            // Validate Achievement object and relationship access
            Schema.DescribeSObjectResult achievementDescribe =
                Achievement__c.SObjectType.getDescribe();

            Map<String, Schema.SObjectField> achievementFieldMap =
                achievementDescribe.fields.getMap();

            if (
                !achievementDescribe.isAccessible() ||
                !achievementFieldMap.containsKey('Review_Feedback__c') ||
                !achievementFieldMap.get('Review_Feedback__c')
                    .getDescribe().isAccessible()
            ) {
                throw new AuraHandledException(
                    'You do not have access to Achievement feedback relationships.'
                );
            }

            // Collect Employer Feedback record IDs
            Set<Id> feedbackIds = new Set<Id>();

            for (TimelineRow row : response.achievements) {
                feedbackIds.add(row.recordId);
                row.achievementCount = 0;
            }

            // Count linked Achievement records
            String countQuery =
                'SELECT Review_Feedback__c feedbackId, COUNT(Id) achievementCount ' +
                'FROM Achievement__c ' +
                'WHERE Review_Feedback__c IN :feedbackIds ' +
                'GROUP BY Review_Feedback__c';

            List<AggregateResult> countResults =
                (List<AggregateResult>) Database.queryWithBinds(
                    countQuery,
                    new Map<String, Object>{
                        'feedbackIds' => feedbackIds
                    },
                    AccessLevel.USER_MODE
                );

            Map<Id, Integer> achievementCounts =
                new Map<Id, Integer>();

            for (AggregateResult result : countResults) {

                achievementCounts.put(
                    (Id) result.get('feedbackId'),
                    (Integer) result.get('achievementCount')
                );
            }

            // Assign counts to feedback rows
            for (TimelineRow row : response.achievements) {

                if (achievementCounts.containsKey(row.recordId)) {

                    row.achievementCount =
                        achievementCounts.get(row.recordId);
                }
            }
        }

        // 12. Calculate yearly averages for Employer Feedback
        if (isEmployerFeedback) {

            for (String year : yearlyTotals.keySet()) {

                YearAverage average = new YearAverage();

                average.year = year;

                average.technicalSkillAverage =
                    yearlyCounts.get(year).get(
                        'Technical_Skill_Rating__c'
                    ) > 0
                    ? yearlyTotals.get(year).get(
                        'Technical_Skill_Rating__c'
                    ) /
                    yearlyCounts.get(year).get(
                        'Technical_Skill_Rating__c'
                    )
                    : null;

                average.communicationAverage =
                    yearlyCounts.get(year).get(
                        'Communication_Rating__c'
                    ) > 0
                    ? yearlyTotals.get(year).get(
                        'Communication_Rating__c'
                    ) /
                    yearlyCounts.get(year).get(
                        'Communication_Rating__c'
                    )
                    : null;

                average.teamworkAverage =
                    yearlyCounts.get(year).get(
                        'Teamwork_Rating__c'
                    ) > 0
                    ? yearlyTotals.get(year).get(
                        'Teamwork_Rating__c'
                    ) /
                    yearlyCounts.get(year).get(
                        'Teamwork_Rating__c'
                    )
                    : null;

                average.clientImpactAverage =
                    yearlyCounts.get(year).get(
                        'Client_Impact_Rating__c'
                    ) > 0
                    ? yearlyTotals.get(year).get(
                        'Client_Impact_Rating__c'
                    ) /
                    yearlyCounts.get(year).get(
                        'Client_Impact_Rating__c'
                    )
                    : null;

                average.overallAverage =
                    yearlyCounts.get(year).get(
                        'Overall_Rating__c'
                    ) > 0
                    ? yearlyTotals.get(year).get(
                        'Overall_Rating__c'
                    ) /
                    yearlyCounts.get(year).get(
                        'Overall_Rating__c'
                    )
                    : null;

                response.yearAverages.add(average);
            }
        }

        return response;
    }

    // Retrieves field metadata and help text from any object's field set
    private static List<FieldInfo> getFieldSetFields(
        String objectName,
        String fieldSetName
    ) {

        if (String.isBlank(fieldSetName)) {
            throw new AuraHandledException(
                'Field set name is required.'
            );
        }

        Schema.SObjectType objectType =
            Schema.getGlobalDescribe().get(objectName);

        if (objectType == null) {
            throw new AuraHandledException(
                'Invalid object: ' + objectName
            );
        }

        Schema.DescribeSObjectResult objectDescribe =
            objectType.getDescribe();

        Schema.FieldSet fieldSet =
            objectDescribe.fieldSets.getMap().get(fieldSetName);

        if (fieldSet == null) {
            throw new AuraHandledException(
                'Field set not found: ' + fieldSetName
            );
        }

        List<FieldInfo> result = new List<FieldInfo>();

        Map<String, Schema.SObjectField> fieldsMap =
            objectDescribe.fields.getMap();

        for (Schema.FieldSetMember member : fieldSet.getFields()) {

            String path = member.getFieldPath();

            // Supports direct fields in field sets
            Schema.SObjectField fieldToken = fieldsMap.get(path);

            if (fieldToken == null) {
                continue;
            }

            Schema.DescribeFieldResult fieldDescribe =
                fieldToken.getDescribe();

            if (!fieldDescribe.isAccessible()) {
                continue;
            }

            FieldInfo info = new FieldInfo();

            info.fieldPath = path;
            info.label = member.getLabel();
            info.type = String.valueOf(member.getType());
            info.helpText = fieldDescribe.getInlineHelpText();

            result.add(info);
        }

        return result;
    }

    // Adds field API names to the query field collection
    private static void addFieldPaths(
        List<FieldInfo> fields,
        Set<String> selectedFields
    ) {

        for (FieldInfo field : fields) {
            selectedFields.add(field.fieldPath);
        }
    }

    // Retrieves field values dynamically from any SObject
    private static Map<String, Object> getFieldValues(
        SObject record,
        List<FieldInfo> fields
    ) {

        Map<String, Object> values =
            new Map<String, Object>();

        for (FieldInfo field : fields) {

            values.put(
                field.fieldPath,
                record.get(field.fieldPath)
            );
        }

        return values;
    }
}
