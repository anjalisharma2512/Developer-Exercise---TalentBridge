
import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import CONSULTANT_FIELD from '@salesforce/schema/Talent_Review__c.Consultant__c';
import getTimelineData from '@salesforce/apex/AchievementTimelineController.getTimelineData';

import {
    MessageContext,
    subscribe,
    publish,
    APPLICATION_SCOPE
} from 'lightning/messageService';

import ACHIEVEMENT_REFRESH
    from '@salesforce/messageChannel/AchievementRefresh__c';

export default class AchievementTimeline extends LightningElement {

    // Properties configured through Lightning App Builder
    @api title = 'Consultant Achievements';

    // Generic object configuration
    @api objectName = 'Achievement__c';
    @api recordTypeName = '';
    @api dateField = 'Date__c';
    @api consultantField = 'Consultant__c';
    @api fieldSetName = '';

    // Employer Feedback optional features
    @api showYearAverage;
    @api showAchievementCount;
    @api showNewAchievementButton;

    // Achievement-specific field sets
    @api headerFieldSet = 'Achievement_Header';
    @api scoresFieldSet = 'Achievement_Scores';
    @api detailsFieldSet = 'Achievement_Details';

    @api sortOrder = 'Newest First';

    // Employer Feedback field sets
    @api employerHeaderFieldSetName = 'Employer_Feedback_Header';
    @api employerCommentsFieldSetName = 'Employer_Feedback_Comments';

    // New Achievement modal state
    isNewAchievementModalOpen = false;
    selectedFeedbackId;

    // Current Lightning record page context
    @api recordId;
    @api objectApiName;

    // Talent Review record information
    talentReview;
    wiredTimelineResult;

    // Component state
    yearGroups = [];
    error;
    isLoading = true;

    headerFields = [];
    scoreFields = [];
    detailsFields = [];

    activeSectionName = [];

    // Lightning Message Service
    @wire(MessageContext)
    messageContext;

    subscription = null;

    // Determine whether the component is on a Talent Review page
    get talentReviewId() {
        return this.objectApiName === 'Talent_Review__c'
            ? this.recordId
            : undefined;
    }

    // Fetch Talent Review to obtain its Consultant lookup
    @wire(getRecord, {
        recordId: '$talentReviewId',
        fields: [CONSULTANT_FIELD]
    })
    wiredTalentReview({ data, error }) {
        if (data) {
            this.talentReview = data;
            this.error = undefined;
        } else if (error) {
            console.error(
                'Talent Review Record Error:',
                JSON.stringify(error)
            );

            this.error = error;
            this.isLoading = false;
        }
    }

    // Get Consultant Id based on current page
    get consultantId() {
        if (this.objectApiName === 'Consultant__c') {
            return this.recordId;
        }

        if (
            this.objectApiName === 'Talent_Review__c' &&
            this.talentReview
        ) {
            return getFieldValue(
                this.talentReview,
                CONSULTANT_FIELD
            );
        }

        return undefined;
    }

    // Convert sort selection into Boolean for Apex
    get newestFirst() {
        return this.sortOrder !== 'Oldest First';
    }

    // Determine which layout to display
    get isAchievement() {
        return this.objectName === 'Achievement__c';
    }

    get isSelfReview() {
        return this.objectName === 'Review_Feedback__c' &&
            this.recordTypeName === 'Self_Review';
    }

    get isEmployerFeedback() {
        return this.objectName === 'Review_Feedback__c' &&
            this.recordTypeName === 'Employer_Feedback';
    }

    // Open the New Achievement popup
    handleNewAchievement(event) {
        this.selectedFeedbackId =
            event.currentTarget.dataset.feedbackId;

        this.isNewAchievementModalOpen = true;
    }

    // Close the popup
    handleCloseModal() {
        this.isNewAchievementModalOpen = false;
        this.selectedFeedbackId = undefined;
    }

    // Call Apex and retrieve records
    @wire(getTimelineData, {
        consultantId: '$consultantId',
        newestFirst: '$newestFirst',
        objectName: '$objectName',
        recordTypeName: '$recordTypeName',
        dateField: '$dateField',
        consultantField: '$consultantField',
        fieldSetName: '$fieldSetName',
        headerFieldSetName: '$headerFieldSet',
        scoresFieldSetName: '$scoresFieldSet',
        detailsFieldSetName: '$detailsFieldSet',
        employerHeaderFieldSetName: '$employerHeaderFieldSetName',
        employerCommentsFieldSetName: '$employerCommentsFieldSetName'
    })
    wiredTimeline(result) {
        this.wiredTimelineResult = result;

        const { data, error } = result;

        if (data) {
            console.log(
                'FULL TIMELINE RESPONSE:',
                JSON.stringify(data)
            );

            this.error = undefined;
            this.groupRecordsByYear(data);
            this.isLoading = false;

        } else if (error) {
            console.error(
                'Timeline Apex Error:',
                JSON.stringify(error)
            );

            this.error = error;
            this.yearGroups = [];
            this.activeSectionName = [];
            this.isLoading = false;
        }
    }

    // Prepare fields for displaying in HTML
    prepareFields(fields, values) {
        values = values || {};

        return (fields || []).map(field => {
            const fieldValue = values[field.fieldPath];

            return {
                ...field,

                value: fieldValue == null
                    ? ''
                    : String(fieldValue),

                isName: field.fieldPath === 'Name',

                hasHelpText: Boolean(field.helpText)
            };
        });
    }

    // Group Achievements, Self Reviews and Employer Feedback by year
    groupRecordsByYear(data) {
        this.headerFields = data.headerFields || [];
        this.scoreFields = data.scoreFields || [];
        this.detailsFields = data.detailsFields || [];

        const records = data.achievements || [];
        const groupedData = {};

        // Prepare a lookup of yearly averages
        const averageByYear = {};

        (data.yearAverages || []).forEach(average => {
            averageByYear[average.year] = average;
        });

        // Prepare rating values for display
        const ratingFields = [
            {
                fieldPath: 'Technical_Skill_Rating__c',
                label: 'Technical Skill'
            },
            {
                fieldPath: 'Communication_Rating__c',
                label: 'Communication'
            },
            {
                fieldPath: 'Teamwork_Rating__c',
                label: 'Teamwork'
            },
            {
                fieldPath: 'Client_Impact_Rating__c',
                label: 'Client Impact'
            }
        ];

        const formatRating = value => {
            return value == null
                ? '—'
                : Number(value).toFixed(2);
        };

        records.forEach(record => {
            // Skip records without a date
            if (!record.achievementDate) {
                return;
            }

            const year = record.achievementDate.substring(0, 4);

            // Prepare the four ratings
            const ratingDisplayFields = this.isEmployerFeedback
                ? ratingFields.map(field => ({
                    ...field,
                    value: formatRating(
                        record.ratingValues?.[field.fieldPath]
                    )
                }))
                : [];

            // Create a display-ready record
            const displayRecord = {
                ...record,

                headerDisplayFields: this.prepareFields(
                    this.headerFields,
                    record.headerValues
                ),

                scoreDisplayFields: this.prepareFields(
                    this.scoreFields,
                    record.scoreValues
                ),

                detailsDisplayFields: this.prepareFields(
                    this.detailsFields,
                    record.detailsValues
                ),

                ratingDisplayFields,

                recordUrl:
                    `/lightning/r/${this.objectName}/${record.recordId}/view`,

                achievementCountLabel:
                    `${record.achievementCount || 0} Achievements`
            };

            // Create year group if it does not exist
            if (!groupedData[year]) {
                groupedData[year] = [];
            }

            groupedData[year].push(displayRecord);
        });

        // Convert grouped records into an array
        const groups = Object.keys(groupedData).map(year => {
            const average = averageByYear[year];

            return {
                year,
                count: groupedData[year].length,
                label: `${year} (${groupedData[year].length})`,
                achievements: groupedData[year],

                // Prepare yearly averages for display
                yearAverageDisplayFields:
                    this.isEmployerFeedback && average
                        ? [
                            {
                                label: 'Technical Skill',
                                value: formatRating(
                                    average.technicalSkillAverage
                                )
                            },
                            {
                                label: 'Communication',
                                value: formatRating(
                                    average.communicationAverage
                                )
                            },
                            {
                                label: 'Teamwork',
                                value: formatRating(
                                    average.teamworkAverage
                                )
                            },
                            {
                                label: 'Client Impact',
                                value: formatRating(
                                    average.clientImpactAverage
                                )
                            },
                            {
                                label: 'Overall Rating',
                                value: formatRating(
                                    average.overallAverage
                                )
                            }
                        ]
                        : []
            };
        });

        // Sort years according to selected order
        groups.sort((a, b) => {
            return this.newestFirst
                ? Number(b.year) - Number(a.year)
                : Number(a.year) - Number(b.year);
        });

        this.yearGroups = groups;

        // Open the first year by default
        this.activeSectionName = groups.length > 0
            ? [groups[0].year]
            : [];
    }

    // Refresh records when user clicks refresh button
    async handleRefresh() {
        if (!this.wiredTimelineResult) {
            return;
        }

        this.isLoading = true;

        try {
            await refreshApex(this.wiredTimelineResult);
        } catch (error) {
            this.error = error;

            console.error(
                'Timeline Refresh Error:',
                JSON.stringify(error)
            );
        } finally {
            this.isLoading = false;
        }
    }

    // Handle accordion section changes
    handleSectionToggle(event) {
        this.activeSectionName = event.detail.openSections;
    }

    // Empty state check
    get hasAchievements() {
        return this.yearGroups.length > 0;
    }

    // Error state check
    get hasError() {
        return Boolean(this.error);
    }

    // Add Consultant and Feedback IDs before saving
    handleAchievementSubmit(event) {
        event.preventDefault();

        const fields = event.detail.fields;

        fields.Consultant__c = this.consultantId;
        fields.Review_Feedback__c = this.selectedFeedbackId;

        this.template
            .querySelector('lightning-record-edit-form')
            .submit(fields);
    }

    // Handle successful save
    async handleAchievementSuccess(event) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Achievement created successfully!',
                variant: 'success'
            })
        );

        this.handleCloseModal();

        try {
            // Refresh current Employer Feedback component
            await refreshApex(this.wiredTimelineResult);
        } finally {
            // Notify other Achievement Timeline components
            publish(
                this.messageContext,
                ACHIEVEMENT_REFRESH,
                {
                    consultantId: this.consultantId
                }
            );
        }
    }

    // Handle save errors
    handleAchievementError(event) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: event.detail?.message ||
                    'Unable to create Achievement.',
                variant: 'error'
            })
        );
    }

    // Subscribe to Achievement refresh messages
    renderedCallback() {
        if (!this.subscription && this.messageContext) {
            this.subscription = subscribe(
                this.messageContext,
                ACHIEVEMENT_REFRESH,
                (message) => this.handleAchievementRefresh(message),
                { scope: APPLICATION_SCOPE }
            );
        }
    }

    // Refresh matching Consultant's timeline
    async handleAchievementRefresh(message) {
        if (
            message.consultantId === this.consultantId &&
            this.wiredTimelineResult
        ) {
            await refreshApex(this.wiredTimelineResult);
        }
    }
}
