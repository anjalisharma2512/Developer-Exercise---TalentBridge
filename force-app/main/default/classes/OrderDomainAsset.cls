public with sharing class OrderDomainAsset {
    public static void createAsset(List<Order> newOrders, Map<Id, Order> oldMap) {
        
        Set<Id> activatedOrderIds = new Set<Id>();
        
        //identify the newly activated orders
        for(Order ord : newOrders) {
            Order oldOrder = oldMap.get(ord.Id);
            
            if(ord.Status == 'Activated' && oldOrder.Status != 'Activated') {
                activatedOrderIds.add(ord.Id);
            }
        }
        
        if(activatedOrderIds.isEmpty()) {
            return;
        }
        
        //fetch software order products
        List<OrderItem> orderItems = [
            Select Id, OrderId, Order.Name, Order.OrderNumber, 
            Order.AccountId, Order.OpportunityId, Product2Id,
            Product2.ProductCode, Quantity, UnitPrice
            from OrderItem
            where OrderId IN :activatedOrderIds
            AND Product2.Family = 'Software'
            WITH USER_MODE
        ];
        
        //list for asset to insert
        List<Asset> assetsToInsert = new List<Asset>();
        
        //process each order product
        for (OrderItem item : orderItems) {
            String orderName = String.isBlank(item.Order.Name)
                ? item.Order.OrderNumber
                : item.Order.Name;
            
            // create one asset per unit
            for (Integer i = 1; i <= item.quantity; i++) {
                Asset newAsset = new Asset(
                    Name = 'Asset ' +
                    orderName + ' ' +
                    item.Product2.ProductCode +
                    ' - ' + i,
                
                AccountId = item.Order.AccountId,
                Opportunity__c = item.Order.OpportunityId,
                Order__c = item.OrderId,
                Product2Id = item.Product2Id,
                Price = item.UnitPrice,
                PurchaseDate = Date.today(),
                Status = 'Purchased',
                Quantity = 1
                    );
                
                assetsToInsert.add(newAsset);
            }
        }
        if (!assetsToInsert.isEmpty()) {
            insert as user assetsToInsert;
            
            OrderDomainEntitlement.createEntitlements(
                assetsToInsert
                );
        }
        
    }
}