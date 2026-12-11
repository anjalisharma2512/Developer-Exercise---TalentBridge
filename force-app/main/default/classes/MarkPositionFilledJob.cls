
public without sharing class MarkPositionFilledJob
    implements Queueable {

    private Set<Id> positionIds;

    public MarkPositionFilledJob(Set<Id> positionIds) {
        this.positionIds = positionIds;
    }

    public void execute(QueueableContext context) {

        List<Position__c> positionsToUpdate = [
            SELECT Id, Openings__c, Status__c
            FROM Position__c
            WHERE Id IN :positionIds
            AND Status__c = 'Open'
            AND Openings__c = 0
        ];

        for (Position__c position : positionsToUpdate) {
            position.Status__c = 'Filled';
        }

        if (!positionsToUpdate.isEmpty()) {
            Database.update(positionsToUpdate, false);
        }
    }
}
