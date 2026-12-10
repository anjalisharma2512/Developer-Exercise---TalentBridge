public with sharing class CloseOldPositionsBatch
    implements Database.Batchable<Position__c> {

    public Iterable<Position__c> start(Database.BatchableContext bc) {

        Date todayDate = Date.today();
        Date ninetyDaysAgo = todayDate.addDays(-90);

        return [
            SELECT Id, Status__c
            FROM Position__c
            WHERE Status__c = 'Open'
            AND Id NOT IN (
                SELECT Position__c
                FROM Hiring__c
                WHERE Hire_Date__c >= :ninetyDaysAgo
                AND Hire_Date__c <= :todayDate
            )
        ];
    }

    public void execute(
        Database.BatchableContext bc,
        List<Position__c> scope
    ) {

        for (Position__c position : scope) {
            position.Status__c = 'Closed';
        }

        Database.update(scope, false, AccessLevel.USER_MODE);
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Old positions batch completed.');
    }
}
