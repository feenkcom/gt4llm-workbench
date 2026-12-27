"
I am an example record of the type block in a role of my own, exampleHook, to show that a type is unique within its role only.

The same type name can mean another class in another role, and a record is read by its role and type. My class is no built-in class of the record types, so my type without a vendor.name namespace is a problem until my package is named built-in. {{gtMethod:GtLOperationPlanExamples>>#aTypeWithoutANamespaceIsAProblemOutsideTheBuiltInPackages}} and {{gtMethod:GtLOperationPlanExamples>>#recordsAreTypedPerRoleWithTypeVersionsMigrationsAndAliases}} use me.
"
Class {
	#name : 'GtLExampleOtherRoleBlockAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleOtherRoleBlockAction class >> jsonRole [
	^ #exampleHook
]

{ #category : 'declaring' }
GtLExampleOtherRoleBlockAction class >> jsonType [
	^ 'block'
]

{ #category : 'declaring' }
GtLExampleOtherRoleBlockAction class >> parameters [
	^ {GtLParameter named: #source kind: #string}
]

{ #category : 'accessing' }
GtLExampleOtherRoleBlockAction >> label [
	^ 'Example hook block'
]

{ #category : 'running' }
GtLExampleOtherRoleBlockAction >> performIn: aStep [
]
