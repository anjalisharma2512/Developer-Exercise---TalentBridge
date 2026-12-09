
public class ReviewFeedbackTriggerHandler {

    public static void recalculate(
        List<Review_Feedback__c> newRecords,
        List<Review_Feedback__c> oldRecords
    ) {
        Set<Id> consultantIds = new Set<Id>();

        // Collect Consultant IDs from new records
        if (newRecords != null) {
            for (Review_Feedback__c feedback : newRecords) {
                if (feedback.Consultant__c != null) {
                    consultantIds.add(feedback.Consultant__c);
                }
            }
        }

        // Also collect IDs from old records.
        // Important when feedback moves to another consultant.
        if (oldRecords != null) {
            for (Review_Feedback__c feedback : oldRecords) {
                if (feedback.Consultant__c != null) {
                    consultantIds.add(feedback.Consultant__c);
                }
            }
        }

        if (consultantIds.isEmpty()) {
            return;
        }

        // Calculate average rating for eligible feedback
        Map<Id, Decimal> averageRatings = new Map<Id, Decimal>();

        for (AggregateResult result : [
            SELECT Consultant__c consultantId,
                   AVG(Overall_Rating__c) avgRating
            FROM Review_Feedback__c
            WHERE Consultant__c IN :consultantIds
            AND Status__c = 'Submitted'
            AND RecordType.DeveloperName = 'Employer_Feedback'
            GROUP BY Consultant__c
        ]) {
            averageRatings.put(
                (Id) result.get('consultantId'),
                (Decimal) result.get('avgRating')
            );
        }

        // Update affected consultants
        List<Consultant__c> consultantsToUpdate =
            new List<Consultant__c>();

        for (Id consultantId : consultantIds) {
            consultantsToUpdate.add(
                new Consultant__c(
                    Id = consultantId,
                    Average_Rating__c = averageRatings.get(consultantId)
                )
            );
        }

        if (!consultantsToUpdate.isEmpty()) {
            update consultantsToUpdate;
        }
    }
}
