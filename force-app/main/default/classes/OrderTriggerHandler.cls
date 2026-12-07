public with sharing class OrderTriggerHandler {
    public static void run() {
         List<Order> newOrders =
            (List<Order>) Trigger.new;

        Map<Id, Order> oldMap =
            (Map<Id, Order>) Trigger.oldMap;

        switch on Trigger.operationType {
            when AFTER_UPDATE {
                OrderDomainAsset.createAsset(newOrders, oldMap);

                OrderDomainShipping.updateShippedAssests(newOrders, oldMap);

                //collect opportunitites for Orders newly marked as Shipped
                Set<Id> opportunityIds = new Set<Id>();

                for(Order ord : newOrders) {
                    Order oldOrder = oldMap.get(ord.Id);
                    if(ord.status == 'Shipped' && oldOrder.status != 'Shipped' && ord.OpportunityId != null) {
                        opportunityIds.add(ord.OpportunityId);
                    }
                }

                //Run portal user creation for newly shipped orders
                if(!opportunityIds.isEmpty()) {
                    System.enqueueJob(new EmployerPortalUserQueueable(opportunityIds));
                }
            }
        }
    }
}