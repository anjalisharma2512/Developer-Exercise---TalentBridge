import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { CurrentPageReference } from 'lightning/navigation';
import { wire } from 'lwc';

export default class CustomRecordForm extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectApiName;

    @wire(CurrentPageReference)
    getPageReference(pageRef) {
        if (pageRef) {
            this.objectApiName =
                pageRef.state?.c__objectApiName || this.objectApiName;

            console.log('Object API Name:', this.objectApiName);
        }
    }

    //check whether current object is Consultant
    get isConsultant() {
        return this.objectApiName === 'Consultant__c';
    }

    //check whether current object is Account
    get isAccount() {
        return this.objectApiName === 'Account';
    }

    //dynamic form title
    get formTitle() {
        const objectName = this.isConsultant
            ? 'Consultant'
            : 'Account';

        const action = this.recordId
            ? 'Edit'
            : 'New';

        return `${action} ${objectName}`;
    }

    //after saving
    handleSuccess(event) {
        const savedRecordId = event.detail.id;

        console.log('Saved Record ID:', savedRecordId);
        console.log('Object API Name:', this.objectApiName);

        const objectName = this.objectApiName === 'Consultant__c'
            ? 'Consultant'
            : 'Account';

        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: `${objectName} created successfully!`,
                variant: 'success'
            })
        );

        if (savedRecordId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: savedRecordId,
                    objectApiName: this.objectApiName,
                    actionName: 'view'
                }
            });
        } else {
            console.error('No saved record ID received:', event.detail);
        }
    }

    // called when save fails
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