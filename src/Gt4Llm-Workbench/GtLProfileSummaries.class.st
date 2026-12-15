"
I am the answer of the listProfiles tool: the profiles of a workbench, as a view and as the raw data an agent reads.
"
Class {
	#name : 'GtLProfileSummaries',
	#superclass : 'Object',
	#instVars : [
		'profiles'
	],
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'instance creation' }
GtLProfileSummaries class >> of: aWorkbench [
	^ self new
		setProfiles: (aWorkbench profiles
				collect: [ :each | GtLProfileSummary of: each in: aWorkbench ]) asArray
]

{ #category : 'gt-extensions' }
GtLProfileSummaries >> gtProfilesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Profiles';
		priority: 10;
		question: 'Which profiles can the controlling agent launch, and which is used without a profile name?';
		items: [ profiles ];
		column: 'Name'
			text: [ :each | each name ]
			width: 260;
		column: 'Agent'
			text: [ :each | each agent ]
			width: 200;
		column: 'Default'
			text: [ :each | 
				each isQuickStart
					ifTrue: [ 'launchWorkSession' ]
					ifFalse: [ each isDefault ifTrue: [ 'New session' ] ifFalse: [ '' ] ] ]
]

{ #category : 'magritte' }
GtLProfileSummaries >> llmRawDataViewFor: aDataView [
	<gtLlmDataView>
	^ aDataView magritteObject: [ self ]
]

{ #category : 'printing' }
GtLProfileSummaries >> printOn: aStream [
	aStream
		print: profiles size;
		nextPutAll: ' profiles'
]

{ #category : 'accessing' }
GtLProfileSummaries >> profiles [
	^ profiles
]

{ #category : 'magritte' }
GtLProfileSummaries >> profilesDescription [
	<magritteDescription>
	^ MAToManyRelationDescription new
		label: 'Profiles';
		accessor: #profiles;
		classes: {GtLProfileSummary};
		beRequired
]

{ #category : 'initialization' }
GtLProfileSummaries >> setProfiles: anArray [
	profiles := anArray
]
