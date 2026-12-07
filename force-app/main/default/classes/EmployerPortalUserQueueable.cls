public without sharing class EmployerPortalUserQueueable implements Queueable {
    private Set<Id> opportunityIds;

    //constructor to pass in the opportunity ids
    public EmployerPortalUserQueueable(Set<Id> opportunityIds) {
        this.opportunityIds = opportunityIds;
    }

    public void execute(QueueableContext context) {
        // find primary support contact roles
        Set<Id> contactIds = new Set<Id>();

        for(OpportunityContactRole ocr : [
           SELECT ContactId
           FROM OpportunityContactRole
           WHERE OpportunityId IN :opportunityIds
           AND Role = 'Primary Support'
           AND ContactId != null
       ]) {
            contactIds.add(ocr.ContactId);
        }

        if(contactIds.isEmpty()) {
            return;
        }

        //get contact details
        Map<Id, Contact> contactsMap = new Map<Id, Contact>([
           SELECT Id, Email, FirstName, LastName, AccountId
           FROM Contact
           WHERE Id IN :contactIds
       ]);

        //find existing users linked to these contacts
        Map<Id, User> existingUsersMap = new Map<Id, User>();

        for (User existingUser : [
              SELECT Id, ContactID, IsActive
              FROM User
              WHERE ContactId IN :contactIds
       ]) {
            existingUsersMap.put(existingUser.ContactId, existingUser);
        }

        //find the requried external user profile
        List<Profile> profiles = [
           SELECT Id
           FROM Profile
           WHERE Name = 'Customer Community Login User'
           LIMIT 1
       ];

        if(profiles.isEmpty()) {
            throw new PortalUserException('Customer Community Login User profile not found.');
        }

        Id portalProfileId = profiles[0].Id;

        List<User> usersToInsert = new List<User>();
        List<User> usersToActivate = new List<User>();

        //decide which users to create and which to activate
        for(Contact con : contactsMap.values()) {
            if(existingUsersMap.containsKey(con.Id)) {
                User existingUser = existingUsersMap.get(con.Id);

                //user exists but is inactive, so activate them
                if(!existingUser.IsActive) {
                    existingUser.IsActive = true;
                    usersToActivate.add(existingUser);
                }
            } else {
                //user does not exist, so create a new one
                if(con.AccountId == null ||
                    String.isBlank(con.Email) ||
                String.isBlank(con.LastName) ) {
                    System.debug(
                        'Skipping Contact because Account, Email, or Last Name is missing: '
                        + con.Id
                        );
                    continue;
                }

                User newUser = new User();

                newUser.ContactId = con.Id;
                newUser.ProfileId = portalProfileId;
                newUser.Username = 'portal.' + con.Id + '@employerportal.com';

                newUser.Email = con.Email;
                newUser.FirstName = con.FirstName;
                newUser.LastName = con.LastName;
                newUser.Alias = 'p' + String.valueOf(con.Id).substring(0, 7);
                newUser.CommunityNickname =
                    'portal' + String.valueOf(con.Id).substring(0, 12);

                newUser.TimeZoneSidKey = UserInfo.getTimeZone().getID();
                newUser.LocaleSidKey = UserInfo.getLocale();
                newUser.EmailEncodingKey = 'UTF-8';
                newUser.LanguageLocaleKey = UserInfo.getLanguage();

                newUser.IsActive = true;

                usersToInsert.add(newUser);
            }
        }

        //insert new users
        if(!usersToInsert.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(usersToInsert, false);
            for (Integer i = 0; i < insertResults.size(); i++) {
                if (!insertResults[i].isSuccess()) {
                    for (Database.Error err : insertResults[i].getErrors()) {
                        System.debug(
                            'User creation failed: ' + err.getMessage()
                            );
                    }
                }
            }
        }

        //activate existing users
        if(!usersToActivate.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(usersToActivate, false);
            for (Integer i = 0; i < updateResults.size(); i++) {
                if (!updateResults[i].isSuccess()) {
                    for (Database.Error err : updateResults[i].getErrors()) {
                        System.debug(
                            'User activation failed: ' + err.getMessage()
                            );
                    }
                }
            }
        }
    }

    public class PortalUserException extends Exception {}
}