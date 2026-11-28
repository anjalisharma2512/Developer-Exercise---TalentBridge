public with sharing class OrderDomainShipping {
    public static void updateShippedAssests(
        List<Order> newOrders,
        Map<Id, Order> oldMap
    ) {
        Set<Id> shippedOrderIds = new Set<Id>();

        Map<Id, Date> orderShipDateMap = new Map<Id, Date>();

        //identify newly shipped orders
        for (Order ord: newOrders) {
            Order oldOrder = oldMap.get(ord.Id);

            if(ord.Status == 'Shipped' && oldOrder.Status != 'Shipped') {
                shippedOrderIds.add(ord.Id);

                Date shipDate = ord.Ship_Date__c != null
                    ? ord.Ship_Date__c
                    : Date.today();

                orderShipDateMap.put(ord.Id, shipDate);
            }
        }

        if (shippedOrderIds.isEmpty()){
            return;
        }

        //fetch assets of shipped orders
        List<Asset> assetsToUpdate = [
            Select Id, Order__c from Asset
            where Order__c in :shippedOrderIds
            with USER_MODE
        ];

        //update asset fields
        for (Asset ast: assetsToUpdate) {
            ast.Status = 'Shipped';
            ast.ACtual_Ship_Date__c = orderShipDateMap.get(ast.Order__c);
        }

        //update all assets
        if (!assetsToUpdate.isEmpty()) {
            update as user assetsToUpdate;
        }

    }
}