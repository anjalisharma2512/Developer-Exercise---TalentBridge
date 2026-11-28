public with sharing class RecruitmentService {
    
    public class RecruitmentException extends Exception {}
    
    private static Map<String, List<String>> objectCache;
    
    // 1. Names of consultants hired by an employer
    public static List<String> getConsultantNames(Id employerId) {
        
        if (employerId == null ||
        employerId.getSObjectType() != Account.SObjectType) {
            
            throw new RecruitmentException('Invalid employer Id');
        }
        
        List<Account> employers = [
            SELECT Id
            FROM Account
            WHERE Id = :employerId
            WITH USER_MODE
            LIMIT 1
        ];
        
        if (employers.isEmpty()) {
            throw new RecruitmentException('Employer not found');
        }
        
        List<String> names = new List<String>();
        Set<Id> consultantIds = new Set<Id>();
        
        for (Hiring__c hiring : [
            SELECT Consultant__c,
                   Consultant__r.First_Name__c,
                   Consultant__r.Last_Name__c
            FROM Hiring__c
            WHERE Employer__c = :employerId
            WITH USER_MODE
        ]) {
            
            if (hiring.Consultant__c != null &&
            !consultantIds.contains(hiring.Consultant__c)) {
                
                consultantIds.add(hiring.Consultant__c);
                
                String firstName =
                    hiring.Consultant__r.First_Name__c;
                
                String lastName =
                    hiring.Consultant__r.Last_Name__c;
                
                String fullName =
                    (String.isBlank(firstName) ? '' : firstName + ' ') +
                    (String.isBlank(lastName) ? '' : lastName);
                
                names.add(fullName.trim());
            }
        }
        
        return names;
    }
    
    //2. Map of employer Ids to sets of consultant Ids
    
    public static Map<Id, Set<Id>> getConsultantsByEmployer() {
        
        Map<Id, Set<Id>> employerConsultants =
            new Map<Id, Set<Id>>();
        
        List<Hiring__c> hirings = [
        SELECT Employer__c, Consultant__c
        FROM Hiring__c
        WHERE Employer__c != null
        AND Consultant__c != null
        WITH USER_MODE
    ];
        
        if (hirings.isEmpty()) {
            throw new RecruitmentException(
                'No hiring records found'
                );
        }
        
        for (Hiring__c hiring : hirings) {
            
            Id employerId = hiring.Employer__c;
            Id consultantId = hiring.Consultant__c;
            
            if (!employerConsultants.containsKey(employerId)) {
                employerConsultants.put(
                    employerId,
                new Set<Id>()
                    );
            }
            
            employerConsultants.get(employerId).add(consultantId);
        }
        
        return employerConsultants;
    }
    
    
    //2. extra version of second
    
    public static Map<Id, Set<Id>> getConsultantsByEmployersExtra(
        Set<Id> employerIds
    ) {
        
        if (employerIds == null || employerIds.isEmpty()) {
            throw new RecruitmentException(
                'Employer Ids cannot be null or empty'
                );
        }
        
        for (Id employerId : employerIds) {
            
            if (employerId == null ||
            employerId.getSObjectType() != Account.SObjectType) {
                
                throw new RecruitmentException(
                    'Invalid employer Id: ' + employerId
                    );
            }
        }
        
        Map<Id, Set<Id>> employerConsultants =
            new Map<Id, Set<Id>>();
        
        List<Hiring__c> hirings = [
        SELECT Employer__c, Consultant__c
        FROM Hiring__c
        WHERE Employer__c IN :employerIds
        AND Consultant__c != null
        WITH USER_MODE
    ];
        
        if (hirings.isEmpty()) {
            throw new RecruitmentException(
                'No hiring records found for given employers'
                );
        }
        
        for (Hiring__c hiring : hirings) {
            
            Id employerId = hiring.Employer__c;
            Id consultantId = hiring.Consultant__c;
            
            if (!employerConsultants.containsKey(employerId)) {
                employerConsultants.put(
                    employerId,
                new Set<Id>()
                    );
            }
            
            employerConsultants.get(employerId).add(consultantId);
        }
        
        return employerConsultants;
    }
    
    //3. count working days between two dates
    public static Integer countWorkingDays(Date startDate, Date endDate) {
        if (startDate == null || endDate == null) {
            throw new RecruitmentException('Start date and end date cannot be null');
        }
        
        if (startDate > endDate) {
            Date temp = startDate;
            startDate = endDate;
            endDate = temp;
        }
        
        Integer totalDays = startDate.daysBetween(endDate) - 1;
        
        if(totalDays <= 0) {
            return 0;
        }
        
        Integer fullWeeks = totalDays / 7;
        Integer remainingDays = Math.mod(totalDays, 7);
        
        Integer workingDays = fullWeeks * 5;
        
        Date currentDate = startDate.addDays(1);
        Date referenceMonday = Date.newInstance(1900, 1, 1);
        
        for (Integer i = 0; i < remainingDays; i++) {
            
            Integer dayOfWeek = Math.mod(
                referenceMonday.daysBetween(currentDate),
            7
                );
            
            if (dayOfWeek < 0) {
                dayOfWeek += 7;
            }
            
            if (dayOfWeek < 5) {
                workingDays++;
            }
            
            currentDate = currentDate.addDays(1);
        }
        
        //extra version of third
        Set<Date> holidayDates = new Set<Date>();
        
        for (Holiday h : [
        SELECT ActivityDate
        FROM Holiday
        WHERE ActivityDate > :startDate
        AND ActivityDate < :endDate
    ]) {
            if (h.ActivityDate != null) {
                holidayDates.add(h.ActivityDate);
            }
        }
        
        //subtract holidays that fall on weekdays
        for (Date holidayDate : holidayDates) {
            Integer dayOfWeek = Math.mod(
                referenceMonday.daysBetween(holidayDate),
            7
                );
            
            if (dayOfWeek < 0) {
                dayOfWeek += 7;
            }
            
            if (dayOfWeek < 5) {
                workingDays--;
            }
        }
        return workingDays;
    }
    
    
    //4.names of all objects in the org
    public static Map<String, List<String>> listOrgObjects() {
        
        if (objectCache != null) {
            return objectCache;
        }
        
        List<String> standardObjects = new List<String>();
        List<String> customObjects = new List<String>();
        
        Map<String, Schema.SObjectType> allObjects = Schema.getGlobalDescribe();
        
        for (String objectName : allObjects.keySet()) {
            Schema.SObjectType sObjectType = allObjects.get(objectName);
            Schema.DescribeSObjectResult describeResult = sObjectType.getDescribe();
            
            if (describeResult.isCustom()) {
                customObjects.add(objectName);
            } else {
                standardObjects.add(objectName);
            }
        }
        
        standardObjects.sort();
        customObjects.sort();
        
        objectCache = new Map<String, List<String>>{
            'Standard' => standardObjects,
            'Custom' => customObjects
        };
        
        return objectCache;
    }
}