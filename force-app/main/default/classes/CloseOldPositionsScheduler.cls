public with sharing class CloseOldPositionsScheduler
    implements Schedulable {

    public void execute(SchedulableContext sc) {

        Database.executeBatch(
            new CloseOldPositionsBatch(),
            200
        );
    }
}
