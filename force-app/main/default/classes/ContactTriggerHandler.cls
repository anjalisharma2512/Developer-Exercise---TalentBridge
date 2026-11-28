public with sharing class ContactTriggerHandler {

    public static void run() {

        List<Contact> newContacts =
            (List<Contact>) Trigger.new;

        Map<Id, Contact> oldMap =
            (Map<Id, Contact>) Trigger.oldMap;

        switch on Trigger.operationType {

            when BEFORE_INSERT {
                ContactDomainPrimaryContact.managePrimaryContactsInsert(
                    newContacts
                );
            }

            when BEFORE_UPDATE {
                ContactDomainPrimaryContact.managePrimaryContactsUpdate(
                    newContacts
                );
            }

            when AFTER_INSERT {
                ContactDomainPrimaryEmail.updatePrimaryContactEmail(
                    newContacts, null
                );

                ContactDomainCountContact.updateContactCount(
                    newContacts, null
                );
            }

            when AFTER_UPDATE {
                ContactDomainPrimaryEmail.updatePrimaryContactEmail(
                    newContacts, oldMap
                );

                ContactDomainCountContact.updateContactCount(
                    newContacts, oldMap
                );
            }

            when AFTER_DELETE {
                ContactDomainPrimaryEmail.updatePrimaryContactEmail(
                    null, oldMap
                );

                ContactDomainCountContact.updateContactCount(
                    null, oldMap
                );
            }
        }
    }
}