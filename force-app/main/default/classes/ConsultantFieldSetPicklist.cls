
global with sharing class ConsultantFieldSetPicklist
    extends VisualEditor.DynamicPickList {

    private static Map<String, Schema.FieldSet> getFieldSets() {

        Schema.SObjectType objectType =
            Consultant__c.SObjectType;

        Schema.DescribeSObjectResult objectDescribe =
            objectType.getDescribe();

        return objectDescribe.fieldSets.getMap();
    }

    global override VisualEditor.DataRow getDefaultValue() {

        Map<String, Schema.FieldSet> fieldSets = getFieldSets();

        List<String> names = new List<String>(fieldSets.keySet());
        names.sort();

        if (names.isEmpty()) {
            return null;
        }

        String firstName = names[0];

        return new VisualEditor.DataRow(
            fieldSets.get(firstName).getLabel(),
            firstName
        );
    }

    global override VisualEditor.DynamicPickListRows getValues() {

        Map<String, Schema.FieldSet> fieldSets = getFieldSets();

        List<String> names = new List<String>(fieldSets.keySet());
        names.sort();

        VisualEditor.DynamicPickListRows rows =
            new VisualEditor.DynamicPickListRows();

        for (String fieldSetName : names) {

            Schema.FieldSet fieldSet = fieldSets.get(fieldSetName);

            rows.addRow(
                new VisualEditor.DataRow(
                    fieldSet.getLabel(),
                    fieldSetName
                )
            );
        }

        return rows;
    }
}
