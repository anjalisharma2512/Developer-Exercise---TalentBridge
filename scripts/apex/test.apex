//Test SOSL 1
String nameToSearch = 'John';

List<List<SObject>> result1 =
    TalentBridgeSearchServiceSOSL.searchPeople(nameToSearch);

System.debug('Consultants: ' + result1[0]);
System.debug('HR Contacts: ' + result1[1]);


//Test SOSL 2
List<List<SObject>> result2 =
    TalentBridgeSearchServiceSOSL.searchMalePeople(nameToSearch);

System.debug('Male Consultants: ' + result2[0]);
System.debug('Male HR Contacts: ' + result2[1]);


//Test SOSL 3
String keyword = 'Apex';

List<Position__c> positions =
    TalentBridgeSearchServiceSOSL.searchPositions(keyword);

for (Position__c pos : positions) {
    System.debug('Position: ' + pos.Name);
    System.debug('Description: ' + pos.Description__c);
}


