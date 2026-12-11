trigger HiringTrigger on Hiring__c (after insert) {

    Map<Id, Integer> hiringCountByPosition =
        new Map<Id, Integer>();

    for (Hiring__c hiring : Trigger.new) {

        if (hiring.Position__c != null) {

            if (!hiringCountByPosition.containsKey(
                hiring.Position__c
            )) {
                hiringCountByPosition.put(
                    hiring.Position__c,
                    0
                );
            }

            hiringCountByPosition.put(
                hiring.Position__c,
                hiringCountByPosition.get(hiring.Position__c) + 1
            );
        }
    }

    // Requirement 2: Reduce position openings
    if (!hiringCountByPosition.isEmpty()) {

        System.enqueueJob(
            new ReducePositionOpeningsJob(
                hiringCountByPosition
            )
        );
    }

    // Requirement 3: Publish hire events
    HiringPlatformEventPublisher.publishHireEvents(
        Trigger.new
    );
}
