public with sharing class EmployerSearchController {
    
    // Number of employers displayed on each page
    private static final Integer PAGE_SIZE = 10;
    
    // Stores the search filters and pagination information
    public class SearchRequest {
        
        @AuraEnabled
        public String nameFilter { get; set; }
        
        @AuraEnabled
        public String domainFilter { get; set; }
        
        @AuraEnabled
        public String industryFilter { get; set; }
        
        @AuraEnabled
        public String billingCityFilter { get; set; }
        
        @AuraEnabled
        public String sortBy { get; set; }
        
        @AuraEnabled
        public String sortDirection { get; set; }
        
        @AuraEnabled
        public String navigation { get; set; }
        
        @AuraEnabled
        public String cursorValue { get; set; }
        
        @AuraEnabled
        public Id cursorId { get; set; }
        
    }
    
    // Stores the search results returned to LWC
    public class SearchResponse {
        
        @AuraEnabled
        public List<Account> employers { get; set; }
        
        @AuraEnabled
        public Integer totalRecords { get; set; }
        
        @AuraEnabled
        public Integer totalPages { get; set; }
        
        @AuraEnabled
        public Integer currentPage { get; set; }
        
        @AuraEnabled
        public Boolean hasNext { get; set; }
        
        @AuraEnabled
        public Boolean hasPrevious { get; set; }
        
        @AuraEnabled
        public String firstCursorValue { get; set; }
        
        @AuraEnabled
        public Id firstCursorId { get; set; }
        
        @AuraEnabled
        public String lastCursorValue { get; set; }
        
        @AuraEnabled
        public Id lastCursorId { get; set; }
    }
    
    
    @AuraEnabled
    public static SearchResponse searchEmployers(SearchRequest request) {
        
        SearchResponse response = new SearchResponse();
        
        if (request == null) {
            request = new SearchRequest();
        }
        
        // 1. Build filter conditions
        List<String> conditions = new List<String>();
        Map<String, Object> bindValues = new Map<String, Object>();
        
        if (String.isNotBlank(request.nameFilter)) {
            conditions.add('Name LIKE :nameValue');
            bindValues.put('nameValue', request.nameFilter.trim() + '%');
        }
        
        if (String.isNotBlank(request.domainFilter)) {
            conditions.add('Domain__c = :domainValue');
            bindValues.put('domainValue', request.domainFilter.trim());
        }
        
        if (String.isNotBlank(request.industryFilter)) {
            conditions.add('Industry = :industryValue');
            bindValues.put('industryValue', request.industryFilter.trim());
        }
        
        if (String.isNotBlank(request.billingCityFilter)) {
            conditions.add('BillingCity LIKE :cityValue');
            bindValues.put('cityValue', request.billingCityFilter.trim() + '%');
        }
        
        String whereClause = conditions.isEmpty()
            ? ''
            : ' WHERE ' + String.join(conditions, ' AND ');
        
        // 2. Count matching employers (without cursor condition)
        String countQuery =
            'SELECT COUNT(Id) totalCount FROM Account' + whereClause;
        
        List<AggregateResult> countResults = Database.queryWithBinds(
            countQuery,
        bindValues,
        AccessLevel.USER_MODE
            );
        
        Integer totalRecords = (Integer) countResults[0].get('totalCount');
        
        // 3. Determine sorting and navigation
        String sortField = getSortField(request);
        String sortDirection = getSortDirection(request);
        
        String navigation = String.isBlank(request.navigation)
            ? 'FIRST'
            : request.navigation;
        
        Boolean isPrevious = navigation == 'PREVIOUS';
        Boolean isLast = navigation == 'LAST';
        Boolean isFirst = navigation == 'FIRST';
        
        Boolean cursorIsNull =
            request.cursorId != null && request.cursorValue == null;
        
        // 4. Apply cursor condition for Next and Previous
        if ((navigation == 'NEXT' || isPrevious) &&
        request.cursorId != null) {
            
            conditions.add(
                getCursorCondition(
                sortField,
            sortDirection,
            navigation == 'NEXT',
            cursorIsNull
                )
                );
            
            if (!cursorIsNull) {
                bindValues.put('cursorValue', request.cursorValue);
            }
            
            bindValues.put('cursorId', request.cursorId);
            
            whereClause = ' WHERE ' + String.join(conditions, ' AND ');
        }
        
        // 5. Reverse query order for Previous and Last
        String querySortDirection = sortDirection;
        String nullOrder = 'NULLS LAST';
        
        if (isPrevious || isLast) {
            querySortDirection = sortDirection == 'ASC' ? 'DESC' : 'ASC';
            nullOrder = 'NULLS FIRST';
        }
        
        // 6. Calculate the query limit
        Integer queryLimit = PAGE_SIZE + 1;
        
        // For LAST navigation, calculate the actual last-page size
        if (isLast) {
            queryLimit = Math.mod(totalRecords, PAGE_SIZE);
            
            if (queryLimit == 0 && totalRecords > 0) {
                queryLimit = PAGE_SIZE;
            }
        }
        
        String searchQuery =
            'SELECT Id, Name, Domain__c, Industry, BillingCity ' +
            'FROM Account' +
            whereClause +
            ' ORDER BY ' + sortField + ' ' + querySortDirection +
            ' ' + nullOrder +
            ', Id ' + querySortDirection +
            ' LIMIT ' + queryLimit;
        
        List<Account> employers = Database.queryWithBinds(
            searchQuery,
        bindValues,
        AccessLevel.USER_MODE
            );
        
        // 7. Check whether an extra record exists
        Boolean hasExtraRecord = employers.size() > PAGE_SIZE;
        
        // Remove the extra record before returning results
        if (hasExtraRecord) {
            employers.remove(PAGE_SIZE);
        }
        
        // 8. Restore original order for Previous and Last
        if (isPrevious || isLast) {
            List<Account> reversedEmployers = new List<Account>();
            
            for (Integer i = employers.size() - 1; i >= 0; i--) {
                reversedEmployers.add(employers[i]);
            }
            
            employers = reversedEmployers;
        }
        
        // 9. Populate response
        response.employers = employers;
        response.totalRecords = totalRecords;
        response.totalPages = (totalRecords + PAGE_SIZE - 1) / PAGE_SIZE;
        
        if (isFirst) {
            response.hasPrevious = false;
            response.hasNext = hasExtraRecord;
        } else if (navigation == 'NEXT') {
            response.hasPrevious = request.cursorId != null;
            response.hasNext = hasExtraRecord;
        } else if (isPrevious) {
            response.hasPrevious = hasExtraRecord;
            response.hasNext = request.cursorId != null;
        } else if (isLast) {
            response.hasPrevious = totalRecords > 0 && totalRecords > employers.size();
            response.hasNext = false;
        }
        
        // 10. Return first and last cursor values
        if (!employers.isEmpty()) {
            
            Object firstValue = employers[0].get(sortField);
            Object lastValue = employers[employers.size() - 1].get(sortField);
            
            response.firstCursorValue =
                firstValue == null ? null : String.valueOf(firstValue);
            
            response.firstCursorId = employers[0].Id;
            
            response.lastCursorValue =
                lastValue == null ? null : String.valueOf(lastValue);
            
            response.lastCursorId =
                employers[employers.size() - 1].Id;
        }
        
        return response;
    }
    
    
    private static String getSortDirection(SearchRequest request) {
        if (request != null &&
            (request.sortDirection == 'ASC' ||
        request.sortDirection == 'DESC')) {
            return request.sortDirection;
        }
        
        return 'ASC';
    }
    
    
    private static String getCursorCondition(
        String sortField,
    String sortDirection,
    Boolean isNext,
    Boolean cursorIsNull
    ) {
        String operator;
        
        if (isNext) {
            operator = sortDirection == 'ASC' ? '>' : '<';
        } else {
            operator = sortDirection == 'ASC' ? '<' : '>';
        }
        
        // If the cursor's sort-field value is NULL
        if (cursorIsNull) {
            
            // Next: move through records whose sort value is NULL
            if (isNext) {
                return sortField + ' = NULL AND Id ' +
                    operator + ' :cursorId';
            }
            
            // Previous: include earlier NULL records and all non-null records
            return '(' +
                '(' + sortField + ' = NULL AND Id ' + operator + ' :cursorId) ' +
                'OR ' + sortField + ' != NULL)';
        }
        
        // Cursor has a non-null sort-field value
        if (isNext) {
            return '(' +
                sortField + ' ' + operator + ' :cursorValue ' +
                'OR (' + sortField + ' = :cursorValue ' +
                'AND Id ' + operator + ' :cursorId) ' +
                'OR ' + sortField + ' = NULL)';
        }
        
        return '(' +
            sortField + ' ' + operator + ' :cursorValue ' +
            'OR (' + sortField + ' = :cursorValue ' +
            'AND Id ' + operator + ' :cursorId))';
    }
    
    private static String getSortField(SearchRequest request) {
        
        Map<String, String> allowedFields = new Map<String, String>{
            'Name' => 'Name',
            'Domain__c' => 'Domain__c',
            'Industry' => 'Industry',
            'BillingCity' => 'BillingCity'
        };
        
        if (request != null &&
        allowedFields.containsKey(request.sortBy)) {
            return allowedFields.get(request.sortBy);
        }
        
        return 'Name';
    }
}