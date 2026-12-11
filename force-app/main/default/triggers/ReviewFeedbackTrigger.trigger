trigger ReviewFeedbackTrigger on Review_Feedback__c (
    after insert,
    after update,
    after delete,
    after undelete
) {
    ReviewFeedbackTriggerHandler.recalculate(
        Trigger.isDelete ? null : Trigger.new,
        Trigger.isInsert || Trigger.isUndelete ? null : Trigger.old
    );
}
