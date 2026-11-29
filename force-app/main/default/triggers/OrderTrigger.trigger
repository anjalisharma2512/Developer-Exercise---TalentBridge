trigger OrderTrigger on Order (after update) {
    OrderTriggerHandler.run();
}