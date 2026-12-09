import { LightningElement, api, wire } from 'lwc';

import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import CONSULTANT_LOOKUP_FIELD
    from '@salesforce/schema/Talent_Review__c.Consultant__c';

import getConsultantSummary
    from '@salesforce/apex/ConsultantSummaryController.getConsultantSummary';

export default class ConsultantSummary extends LightningElement {

    // Record page information
    _recordId;
    _objectApiName;

    consultantId;
    talentReviewRecordId;

    // App Builder properties
    @api title = 'Consultant Summary';
    @api showHeader = false;
    @api columns = 2;
    @api fieldSetName;

    // Component data
    fields = [];
    errorMessage;
    hasLoaded = false;

    // Receive the current record ID
    @api
    get recordId() {
        return this._recordId;
    }

    set recordId(value) {
        this._recordId = value;
        this.setRecordContext();
    }

    // Receive the current object's API name
    @api
    get objectApiName() {
        return this._objectApiName;
    }

    set objectApiName(value) {
        this._objectApiName = value;
        this.setRecordContext();
    }

    // Identify whether the component is on a
    // Consultant page or a Talent Review page
    setRecordContext() {

        if (!this._recordId || !this._objectApiName) {
            return;
        }

        if (this._objectApiName === 'Consultant__c') {

            this.consultantId = this._recordId;
            this.talentReviewRecordId = undefined;

        } else if (this._objectApiName === 'Talent_Review__c') {

            this.consultantId = undefined;
            this.talentReviewRecordId = this._recordId;
        }
    }

    // When placed on a Talent Review page,
    // retrieve its related Consultant
    @wire(getRecord, {
        recordId: '$talentReviewRecordId',
        fields: [CONSULTANT_LOOKUP_FIELD]
    })
    wiredTalentReview({ data, error }) {

        if (data) {

            this.consultantId = getFieldValue(
                data,
                CONSULTANT_LOOKUP_FIELD
            );

            this.errorMessage = undefined;

        } else if (error) {

            this.errorMessage =
                'Unable to retrieve the Consultant from this Talent Review.';
        }
    }

    // Retrieve the selected Field Set's Consultant values
    @wire(getConsultantSummary, {
        consultantId: '$consultantId',
        fieldSetName: '$fieldSetName'
    })
    wiredSummary({ data, error }) {

        if (data) {

            this.fields = data;
            this.errorMessage = undefined;
            this.hasLoaded = true;

        } else if (error) {

            this.fields = [];

            this.errorMessage =
                error.body?.message ||
                error.message ||
                'Unable to retrieve Consultant details.';

            this.hasLoaded = true;
        }
    }

    // Check whether fields are available
    get hasFields() {
        return this.fields && this.fields.length > 0;
    }

    // Calculate the number of columns
    get gridStyle() {

        const columnCount = Math.min(
            3,
            Math.max(1, Number(this.columns) || 2)
        );

        return `grid-template-columns: repeat(${columnCount}, minmax(0, 1fr));`;
    }

    get showLoading() {
        return this.consultantId &&
            this.fieldSetName &&
            !this.hasLoaded &&
            !this.errorMessage;
    }
}