import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class CustomRecordForm extends NavigationMixin(LightningElement) {

    @api recordId;
    @api objectApiName;
    objectType;

    @wire(CurrentPageReference)
    getPageReference(pageRef) {
        if (pageRef) {
            this.objectType =
                pageRef.state?.c__objectApiName ||
                pageRef.attributes?.objectApiName;
        }
    }

    get effectiveObjectApiName() {
        return this.objectApiName || this.objectType;
    }

    get isConsultant() {
        return this.effectiveObjectApiName === 'Consultant__c';
    }

    get isAccount() {
        return this.effectiveObjectApiName === 'Account';
    }

    // Dynamic form title
    get formTitle() {
        const objectName = this.isConsultant
            ? 'Consultant'
            : 'Employer';

        const action = this.recordId
            ? 'Edit'
            : 'New';

        return `${action} ${objectName}`;
    }

    // Cancel action
    handleCancel() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    // After successfully saving the record
    handleSuccess(event) {
        const savedRecordId = event.detail.id;

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: `${this.isConsultant ? 'Consultant' : 'Employer'} saved successfully!`,
                variant: 'success'
            })
        );

        // Close Quick Action
        this.dispatchEvent(new CloseActionScreenEvent());

        // Navigate to the saved record
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: savedRecordId,
                objectApiName: this.effectiveObjectApiName,
                actionName: 'view'
            }
        });
    }

    // Handle errors while saving
    handleError(event) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: event.detail.message || 'Unable to save record.',
                variant: 'error'
            })
        );
    }
}
