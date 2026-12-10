public with sharing class ConsultantProfilePdfController {
    
    public Talent_Review__c talentReview { get; private set; }
    public Consultant__c consultant { get; private set; }
    public List<Achievement__c> achievements { get; private set; }
    public String consultantName { get; private set; }
    public String pdfFileName { get; private set; }
    
    public class SummaryField {
        public String label { get; set; }
        public String value { get; set; }
    }
    public List<SummaryField> summaryFields { get; private set; }
    
    public class YearlyRating {
        public Integer year { get; set; }
        public Decimal technicalRating { get; set; }
        public Decimal communicationRating { get; set; }
        public Decimal teamworkRating { get; set; }
        public Decimal clientImpactRating { get; set; }
        public Decimal overallRating { get; set; }
    }
    public List<YearlyRating> yearlyRatings { get; private set; }
    
    public ConsultantProfilePdfController() {
        
        // Get the Talent Review record Id from the URL
        Id reviewId = ApexPages.currentPage().getParameters().get('id');
        
        // Retrieve the Talent Review and its related Consultant
        talentReview = [
            SELECT Id, Name, Consultant__c
            FROM Talent_Review__c
            WHERE Id = :reviewId
            WITH USER_MODE
            LIMIT 1
        ];
        
        Schema.DescribeSObjectResult consultantDescribe =
            Consultant__c.SObjectType.getDescribe();
        
        Schema.FieldSet fieldSet = consultantDescribe
            .fieldSets
            .getMap()
            .get('Consultant_Summary_Fields');
        
        Set<String> selectedFields = new Set<String>{
            'Id',
            'First_Name__c',
            'Last_Name__c',
            'Email__c'
        };
        
        for (Schema.FieldSetMember field : fieldSet.getFields()) {
            selectedFields.add(field.getFieldPath());
        }
        
        String queryFields = String.join(
            new List<String>(selectedFields),
        ','
            );
        
        String consultantQuery =
            'SELECT ' + queryFields +
            ' FROM Consultant__c WHERE Id = :consultantId';
        
        consultant = Database.queryWithBinds(
            consultantQuery,
        new Map<String, Object>{
            'consultantId' => talentReview.Consultant__c
        },
        AccessLevel.USER_MODE
            );
        
        loadSummaryFields();
        loadYearlyRatings();
        loadAchievements();
        preparePdfDetails();
        
    }
    
    private void loadSummaryFields() {
        
        summaryFields = new List<SummaryField>();
        
        Schema.SObjectType consultantType = Consultant__c.SObjectType;
        
        Schema.FieldSet fieldSet = consultantType
            .getDescribe()
            .fieldSets
            .getMap()
            .get('Consultant_Summary_Fields');
        
        // Get all fields configured in the field set
        for (Schema.FieldSetMember field : fieldSet.getFields()) {
            
            String fieldPath = field.getFieldPath();
            
            Object fieldValue = consultant.get(fieldPath);
            
            SummaryField item = new SummaryField();
            
            item.label = field.getLabel();
            
            item.value = fieldValue == null
                ? ''
                : String.valueOf(fieldValue);
            
            summaryFields.add(item);
        }
    }
    
    
    private void loadYearlyRatings() {
        
        yearlyRatings = new List<YearlyRating>();
        
        // Retrieve all feedback records for this Consultant
        List<Review_Feedback__c> feedbackRecords = [
        SELECT Date__c,
               Technical_Skill_Rating__c,
               Communication_Rating__c,
               Teamwork_Rating__c,
               Client_Impact_Rating__c,
               Overall_Rating__c
        FROM Review_Feedback__c
        WHERE Consultant__c = :consultant.Id
        AND Date__c != null
        WITH USER_MODE
        ORDER BY Date__c DESC
    ];
        
        // Group feedback records by year
        Map<Integer, List<Review_Feedback__c>> feedbackByYear =
            new Map<Integer, List<Review_Feedback__c>>();
        
        for (Review_Feedback__c feedback : feedbackRecords) {
            
            Integer feedbackYear = feedback.Date__c.year();
            
            if (!feedbackByYear.containsKey(feedbackYear)) {
                feedbackByYear.put(
                    feedbackYear,
                new List<Review_Feedback__c>()
                    );
            }
            
            feedbackByYear.get(feedbackYear).add(feedback);
        }
        
        
        // Process each year's feedback records
        for (Integer feedbackYear : feedbackByYear.keySet()) {
            
            List<Review_Feedback__c> yearFeedback =
                feedbackByYear.get(feedbackYear);
            
            Decimal technicalTotal = 0;
            Decimal communicationTotal = 0;
            Decimal teamworkTotal = 0;
            Decimal clientImpactTotal = 0;
            Decimal overallTotal = 0;
            
            Integer technicalCount = 0;
            Integer communicationCount = 0;
            Integer teamworkCount = 0;
            Integer clientImpactCount = 0;
            Integer overallCount = 0;
            
            // Calculate totals and counts independently
            for (Review_Feedback__c feedback : yearFeedback) {
                
                if (feedback.Technical_Skill_Rating__c != null) {
                    technicalTotal += feedback.Technical_Skill_Rating__c;
                    technicalCount++;
                }
                
                if (feedback.Communication_Rating__c != null) {
                    communicationTotal += feedback.Communication_Rating__c;
                    communicationCount++;
                }
                
                if (feedback.Teamwork_Rating__c != null) {
                    teamworkTotal += feedback.Teamwork_Rating__c;
                    teamworkCount++;
                }
                
                if (feedback.Client_Impact_Rating__c != null) {
                    clientImpactTotal += feedback.Client_Impact_Rating__c;
                    clientImpactCount++;
                }
                
                if (feedback.Overall_Rating__c != null) {
                    overallTotal += feedback.Overall_Rating__c;
                    overallCount++;
                }
            }
            
            // Create one row for this year
            YearlyRating rating = new YearlyRating();
            
            rating.year = feedbackYear;
            
            rating.technicalRating = technicalCount > 0
                ? (technicalTotal / technicalCount).setScale(2)
                : null;
            
            rating.communicationRating = communicationCount > 0
                ? (communicationTotal / communicationCount).setScale(2)
                : null;
            
            rating.teamworkRating = teamworkCount > 0
                ? (teamworkTotal / teamworkCount).setScale(2)
                : null;
            
            rating.clientImpactRating = clientImpactCount > 0
                ? (clientImpactTotal / clientImpactCount).setScale(2)
                : null;
            
            rating.overallRating = overallCount > 0
                ? (overallTotal / overallCount).setScale(2)
                : null;
            
            yearlyRatings.add(rating);
            yearlyRatings.sort(new YearlyRatingComparator());
        }
        
        // Display newest year first
        yearlyRatings.sort(new YearlyRatingComparator());
        
    }
    
    public class YearlyRatingComparator implements Comparator<YearlyRating> {
        
        public Integer compare(YearlyRating first, YearlyRating second) {
            
            if (first.year > second.year) {
                return -1;
            }
            
            if (first.year < second.year) {
                return 1;
            }
            
            return 0;
        }
    }
    
    
    private void loadAchievements() {
        
        achievements = [
        SELECT Id,
               Name,
               Date__c,
               Pillars__c,
               Assessment__c,
               Technical_Skill__c,
               Communication__c,
               Teamwork__c,
               Client_Impact__c,
               Details__c,
               Note__c
        FROM Achievement__c
        WHERE Consultant__c = :consultant.Id
        WITH USER_MODE
        ORDER BY Date__c DESC NULLS LAST
    ];
    }
    
    private void preparePdfDetails() {
        consultantName =
            consultant.First_Name__c + ' ' + consultant.Last_Name__c;
        
        pdfFileName =
            talentReview.Name + ' - ' + consultantName + '.pdf';
    }
    
    public PageReference savePdfToRecord() {
        
        // Generate the PDF
        PageReference pdfPage = Page.ConsultantProfilePdf;
        pdfPage.getParameters().put('id', talentReview.Id);
        
        Blob pdfContent = pdfPage.getContentAsPDF();
        
        // Create Salesforce File
        ContentVersion file = new ContentVersion();
        file.Title = pdfFileName.replace('.pdf', '');
        file.PathOnClient = pdfFileName;
        file.VersionData = pdfContent;
        file.FirstPublishLocationId = talentReview.Id;
        
        insert file;
        
        return null;
    }
    
}