public without sharing class HireEventSubscriberHandler {
    public static void handleEvents(List<Hire_Event__e> events) {

        List<Hire_History__c> historyRecords =
            new List<Hire_History__c>();

        for (Hire_Event__e hireEvent : events) {

            if (String.isBlank(hireEvent.Consultant_Id__c) ||
                String.isBlank(hireEvent.Employer_Id__c) ||
                String.isBlank(hireEvent.Position_Id__c)) {

                continue;
            }

            Hire_History__c history = new Hire_History__c();

            history.Consultant__c =
                Id.valueOf(hireEvent.Consultant_Id__c);

            history.Employer__c =
                Id.valueOf(hireEvent.Employer_Id__c);

            history.Position__c =
                Id.valueOf(hireEvent.Position_Id__c);

            history.Hire_Date__c =
                hireEvent.Hire_Date__c;

            history.Hiring_Record_Id__c =
                hireEvent.Hiring_Record_Id__c;

            historyRecords.add(history);
        }

        if (!historyRecords.isEmpty()) {

            Database.SaveResult[] results =
                Database.insert(historyRecords, false);

            for (Integer i = 0; i < results.size(); i++) {

                if (results[i].isSuccess()) {

                    System.debug(
                        'Hire history created: ' +
                        results[i].getId()
                    );

                } else {

                    for (Database.Error err : results[i].getErrors()) {

                        System.debug(
                            LoggingLevel.ERROR,
                            'Hire history creation failed: ' +
                            err.getMessage()
                        );
                    }
                }
            }
        }
    }
}
