trigger AccountTrigger on Account (after insert, after update) {
    Set<Id> accountIds = new Set<Id>();

    for (ACcount acc : Trigger.new) {
        // for new accounts
        if (Trigger.isInsert) {
            if (String.isNotBlank(acc.BillingPostalCode)) {
                accountIds.add(acc.Id);
            }
        }

        // for existing accounts
        if (Trigger.isUpdate) {
            Account oldAccount = Trigger.oldMap.get(acc.Id);

            if (acc.BillingPostalCode != oldAccount.BillingPostalCode &&
                 String.isNotBlank(acc.BillingPostalCode)) {
                    accountIds.add(acc.Id);
            }
        }
    }

    //enqueue one background job
    if (!accountIds.isEmpty()) {
        System.enqueueJob(new PostalCodeLookupJob(new List<Id>(accountIds)));
    }
}