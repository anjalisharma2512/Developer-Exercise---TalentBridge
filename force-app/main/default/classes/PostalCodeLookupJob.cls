public with sharing class PostalCodeLookupJob
implements Queueable, Database.AllowsCallouts {
    
    private List<Id> accountIds;
    
    public PostalCodeLookupJob(List<Id> accountIds) {
        this.accountIds = accountIds;
    }
    
    List<Integration_Log__c> logsToInsert =
        new List<Integration_Log__c>();
    
    public void execute(QueueableContext context) {
        
        // Process at most 100 records per transaction
        Integer batchSize = Math.min(100, accountIds.size());
        
        List<Id> currentIds = new List<Id>();
        List<Id> remainingIds = new List<Id>();
        
        for (Integer i = 0; i < accountIds.size(); i++) {
            if (i < batchSize) {
                currentIds.add(accountIds[i]);
            } else {
                remainingIds.add(accountIds[i]);
            }
        }
        
        // Fetch Accounts
        List<Account> accounts = [
            SELECT Id, BillingPostalCode, BillingCity, BillingState
            FROM Account
            WHERE Id IN :currentIds
            AND BillingPostalCode != null
        ];
        
        List<Account> accountsToUpdate = new List<Account>();
        
        // Call API for each Account
        for (Account acc : accounts) {
            try {
                PostalCodeService.PostalCodeResult result =
                    PostalCodeService.lookup(acc.BillingPostalCode);
                
                Account updatedAccount = new Account(
                    Id = acc.Id,
                BillingCity = result.city,
                BillingState = result.state
                    );
                
                accountsToUpdate.add(updatedAccount);
                
            } catch (Exception e) {
                logsToInsert.add(new Integration_Log__c(
                    API_Name__c = 'India Post PIN API',
                Status__c = 'Failed',
                Postal_Code__c = acc.BillingPostalCode,
                Account__c = acc.Id,
                Error_Message__c = e.getMessage()
                    ));
            }
        }
        
        // Insert failure logs after completing all callouts
        IntegrationLogService.logFailures(logsToInsert);
        
        // Update Accounts after completing callouts
        if (!accountsToUpdate.isEmpty()) {
            Database.update(accountsToUpdate, false);
        }
        
        // Process remaining records in another Queueable job
        if (!remainingIds.isEmpty()) {
            System.enqueueJob(
                new PostalCodeLookupJob(remainingIds)
                );
        }
    }
}