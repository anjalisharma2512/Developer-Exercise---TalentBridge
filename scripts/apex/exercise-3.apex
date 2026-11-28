//recruitmemt service test
//1.get consultant names for an employer
Account employer = [
    SELECT Id, Name
    FROM Account
    WHERE Name = 'TV'
    LIMIT 1
];

List<String> names =
    RecruitmentService.getConsultantNames(employer.Id);

System.debug('Employer: ' + employer.Name);
System.debug('Consultant Names: ' + names);
System.debug('Total Consultants: ' + names.size());


//2. get consultants names with employer name in map
Map<Id, Set<Id>> result =
    RecruitmentService.getConsultantsByEmployer();

System.debug('Employer Consultant Map: ' + result);

for (Id employerId : result.keySet()) {

    System.debug('Employer Id: ' + employerId);

    System.debug('Consultant Ids: ' +
        result.get(employerId));

    System.debug('Total Consultants: ' +
        result.get(employerId).size());
}

//2. extra-> get consultants id from a set of employer ids
Set<Id> employerIds = new Set<Id>();

for (Account acc : [
    SELECT Id
    FROM Account
    WHERE Name IN ('TV', 'Fintrust')
]) {
    employerIds.add(acc.Id);
}

Map<Id, Set<Id>> result =
    RecruitmentService.getConsultantsByEmployersExtra(
        employerIds
    );

System.debug('Selected Employer Ids: ' + employerIds);
System.debug('Result: ' + result);

//3. count working days between two dates
Date startDate = Date.newInstance(2026, 11, 16);
Date endDate = Date.newInstance(2026, 11, 23);

Integer result =
    RecruitmentService.countWorkingDays(
        startDate,
        endDate
    );

System.debug('Start Date: ' + startDate);
System.debug('End Date: ' + endDate);
System.debug('Working Days: ' + result);



//4. list of objects
Map<String, List<String>> result =
    RecruitmentService.listOrgObjects();

System.debug('Standard Objects: ' +
    result.get('Standard'));

System.debug('Custom Objects: ' +
    result.get('Custom'));

System.debug('Total Standard Objects: ' +
    result.get('Standard').size());

System.debug('Total Custom Objects: ' +
    result.get('Custom').size());