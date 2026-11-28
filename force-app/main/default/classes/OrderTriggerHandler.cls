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
            }
        }
    }
}