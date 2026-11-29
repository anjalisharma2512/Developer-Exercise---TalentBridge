
import { LightningElement, track } from 'lwc';

import searchEmployers from
    '@salesforce/apex/EmployerSearchController.searchEmployers';

export default class EmployerSearch extends LightningElement {

    // Stores search filter values
    filters = {
        nameFilter: '',
        domainFilter: '',
        industryFilter: '',
        billingCityFilter: ''
    };

    // Stores employer records returned by Apex
    @track employers = [];

    // Stores pagination information
    totalRecords = 0;
    totalPages = 0;
    currentPage = 1;

    hasNext = false;
    hasPrevious = false;

    // Stores sorting information
    sortBy = 'Name';
    sortDirection = 'ASC';

    // Stores cursor information
    firstCursorValue;
    firstCursorId;
    lastCursorValue;
    lastCursorId;

    isLoading = false;
    errorMessage;

    columns = [
        {
            label: 'Employer Name',
            fieldName: 'recordUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'Name' },
                target: '_self'
            },
            sortable: true
        },
        {
            label: 'Domain',
            fieldName: 'Domain__c',
            type: 'text',
            sortable: true
        },
        {
            label: 'Industry',
            fieldName: 'Industry',
            type: 'text',
            sortable: true
        },
        {
            label: 'Billing City',
            fieldName: 'BillingCity',
            type: 'text',
            sortable: true
        }
    ];

    get disablePrevious() {
        return !this.hasPrevious || this.isLoading;
    }

    get disableNext() {
        return !this.hasNext || this.isLoading;
    }

    get disableFirst() {
        return this.currentPage === 1 || this.isLoading;
    }

    get disableLast() {
        return !this.hasNext || this.isLoading;
    }
    get datatableSortDirection() {
        return this.sortDirection.toLowerCase();
    }

    handleFirst() {
        this.loadEmployers('FIRST');
    }

    handlePrevious() {
        this.loadEmployers('PREVIOUS');
    }

    handleNext() {
        this.loadEmployers('NEXT');
    }

    handleLast() {
        this.loadEmployers('LAST');
    }

    handleSort(event) {

        const fieldName = event.detail.fieldName;

        this.sortBy = fieldName === 'recordUrl'
            ? 'Name'
            : fieldName;

        this.sortDirection =
            event.detail.sortDirection.toUpperCase();

        this.loadEmployers('FIRST');
    }

    // Update filter values whenever the user types
    handleFilterChange(event) {

        const fieldName = event.target.name;
        const fieldValue = event.target.value;

        this.filters = {
            ...this.filters,
            [fieldName]: fieldValue
        };
    }

    // Search employers from the first page
    handleSearch() {
        this.loadEmployers('FIRST');
    }
    get pageInformation() {
        return `Page ${this.currentPage} of ${this.totalPages}`;
    }

    // Calls the Apex controller
    async loadEmployers(navigation) {

        this.isLoading = true;
        this.errorMessage = undefined;

        let cursorValue = null;
        let cursorId = null;

        if (navigation === 'NEXT') {
            cursorValue = this.lastCursorValue;
            cursorId = this.lastCursorId;
        }

        if (navigation === 'PREVIOUS') {
            cursorValue = this.firstCursorValue;
            cursorId = this.firstCursorId;
        }

        try {

            const result = await searchEmployers({
                request: {
                    ...this.filters,
                    sortBy: this.sortBy,
                    sortDirection: this.sortDirection,
                    navigation: navigation,
                    cursorValue: cursorValue,
                    cursorId: cursorId
                }
            });

            this.employers = result.employers.map(employer => ({
                ...employer,
                recordUrl: '/' + employer.Id
            }));

            this.totalRecords = result.totalRecords;
            this.totalPages = result.totalPages;

            // Update current page
            if (navigation === 'FIRST') {
                this.currentPage = 1;
            } else if (navigation === 'LAST') {
                this.currentPage = this.totalPages;
            } else if (navigation === 'NEXT') {
                this.currentPage++;
            } else if (navigation === 'PREVIOUS') {
                this.currentPage--;
            }


            this.hasNext = result.hasNext;
            this.hasPrevious = result.hasPrevious;

            this.firstCursorValue = result.firstCursorValue;
            this.firstCursorId = result.firstCursorId;

            this.lastCursorValue = result.lastCursorValue;
            this.lastCursorId = result.lastCursorId;

        } catch (error) {

            this.errorMessage =
                error.body?.message || 'Something went wrong';

            this.employers = [];

        } finally {
            this.isLoading = false;
        }
    }

    //getter for database sorting
    get datatableSortBy() {
        return this.sortBy === 'Name'
            ? 'recordUrl'
            : this.sortBy;
    }

}
