public with sharing class OrderDomainEntitlement {
    public class EntitlementException extends Exception{}

    public static void createEntitlements(List<Asset> newAssets) {
        if(newAssets == null || newAssets.isEmpty()) {
            return;
        }

        Set<Id> productIds = new Set<Id>();
        Set<Id> opportunityIds = new Set<Id>();

        //collect product and opportunity Ids
        for (Asset ast : newAssets) {
            if(ast.Product2Id != null) {
                productIds.add(ast.Product2Id);
            }

            if(ast.Opportunity__c != null) {
                opportunityIds.add(ast.Opportunity__c);
            }
        }

        //fetch products with POC field
        Map<Id, Product2> productMap = new Map<Id, Product2>([
            Select Id, POC__c from Product2 where 
            Id IN :productIds with USER_MODE
        ]);

        //fetch business hours
        List<BusinessHours> businessHoursList = [
            select Id from BusinessHours where 
            Name = 'HireDesk Support'
            AND IsActive = TRUE
            with USER_MODE LIMIT 1
        ];

        if(businessHoursList.isEmpty()) {
            throw new EntitlementException(
                'HireDesk Support Business Hours not found.'
            );
        }
        
        //fetch primary support contacts
        Map<Id, Set<Id>> opportunityContactMap = new Map<Id, Set<Id>>();

        List<OpportunityContactRole> contactRoles = [
            select opportunityId, ContactId from 
            OpportunityContactRole where OpportunityId in
            :opportunityIds AND Role = 'Primary Support'
            with USER_MODE
        ];

        for (OpportunityContactRole contactRole : contactRoles) {
            if(!opportunityContactMap.containsKey(contactRole.OpportunityId)){
                opportunityContactMap.put(contactRole.opportunityId, new Set<Id>());
            }

            opportunityContactMap.get(contactRole.OpportunityId).add(contactRole.ContactId);
        }

        List<Entitlement> entitlementsToInsert = new List<Entitlement>();

        Map<Id, Id> assetOpportunityMap = new Map<Id, Id>();

        //create entitlement for each asset
        for (Asset ast : newAssets) {
            Product2 product = productMap.get(ast.Product2Id);

            if(product == null) {
                throw new EntitlementException(
                    'Product not found for Asset: ' + ast.Name
                );
            }

            Date startDate = ast.PurchaseDate;
            Date endDate = product.POC__c
                ? startDate.addDays(90)
                : startDate.addDays(365);
            
            Entitlement ent = new Entitlement(
                Name = 'Ent' + ast.Name.substring(6),
                AccountId = ast.AccountId,
                AssetId = ast.Id,
                StartDate = startDate,
                EndDate = endDate,
                BusinessHoursId = businessHoursList[0].Id
            );

            entitlementsToInsert.add(ent);

            assetOpportunityMap.put(ast.Id, ast.Opportunity__c);
        }

        //insert all entitlements
        if(!entitlementsToInsert.isEmpty()) {
            insert as user entitlementsToInsert;
        }

        List<EntitlementContact> contactsToInsert = 
            new List<EntitlementContact>();

        //associate primary support contact
        for (Entitlement ent : entitlementsToInsert) {
            Id opportunityId = assetOpportunityMap.get(ent.AssetId);

            Set<Id> contactIds = opportunityContactMap.get(opportunityId);

            if (contactIds == null){
                continue;
            }

            for(Id contactId : contactIds) {
                EntitlementContact entContact = new EntitlementContact(
                        EntitlementId = ent.Id,
                        ContactId = contactId
                    );

                    contactsToInsert.add(entContact);
            }
            }

            //insert all entitlement contact records
            if(!contactsToInsert.isEmpty()) {
                insert as user contactsToInsert;
            }

        }
    }
