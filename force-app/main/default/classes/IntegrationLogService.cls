public with sharing class IntegrationLogService {

    public static void logFailures(
        List<Integration_Log__c> logRecords
    ) {
        if (logRecords != null && !logRecords.isEmpty()) {
            Database.insert(logRecords, false);
        }
    }
}