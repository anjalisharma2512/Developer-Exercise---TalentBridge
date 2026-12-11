public with sharing class ReducePositionOpeningsJob implements Queueable{
    private Map<Id, Integer> hiringCountByPosition;
    
    public ReducePositionOpeningsJob(Map<Id,Integer> hiringCountByPosition){
        this.hiringCountByPosition = hiringCountByPosition;
    }
    
    public void execute(QueueableContext context) {
        List<Position__c> positions = [
            Select Id, Openings__c, Status__c
            from Position__c
            where Id in :hiringCountByPosition.keySet()
            for update
        ];
        
        List<Position__c> positionsToUpdate = new List<Position__c>();
        
        Set<Id> filledPositionIds = new Set<Id>();
        
        for (Position__c position : positions) {
            Integer hiringCount = hiringCountByPosition.get(position.Id);
            
            Decimal currentOpenings =
                position.Openings__c == null
                ? 0
                : position.Openings__c;
            
            Decimal remainingOpenings = currentOpenings - hiringCount;
            
            if(remainingOpenings < 0) {
                remainingOpenings = 0;
            }
            
            position.Openings__c = remainingOpenings;
            
            positionsToUpdate.add(position);
            
            if(remainingOpenings == 0) {
                filledPositionIds.add(position.Id);
            }
        }
        
        Database.SaveResult[] results = Database.update(positionsToUpdate, false);
        
        Set<Id> successfullyUpdatedIds = new Set<Id>();
        
        for(Integer i = 0; i < results.size(); i++) {
            if(results[i].isSuccess() && filledPositionIds.contains(positionsToUpdate[i].Id)){
                successfullyUpdatedIds.add(positionsToUpdate[i].Id);
            }
        }
        
        if (!successfullyUpdatedIds.isEmpty() && !Test.isRunningTest()) {
            System.enqueueJob(
                new MarkPositionFilledJob(successfullyUpdatedIds)
                );
        }
    }
}