"
I am one kind of requirement in a coverage, such as request, rule or client, with its requirements.

I hold the top-level requirements of my kind; a member of a group is shown below its group, not in my list. A coverage's Requirements view shows me first, with the counts of my requirements by status ({{gtMethod:GtLRequirementCoverage>>#countsOf:}}).
"
Class {
	#name : 'GtLRequirementKind',
	#superclass : 'Object',
	#instVars : [
		'requirements',
		'kindName'
	],
	#category : 'Gt4Llm-Workbench-Requirements-Model',
	#package : 'Gt4Llm-Workbench-Requirements',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLRequirementKind class >> kindName: aName requirements: theRequirements [
	^ self new setKindName: aName requirements: theRequirements
]

{ #category : 'coverage' }
GtLRequirementKind >> coverageChildrenIn: aCoverage [
	^ requirements
]

{ #category : 'coverage' }
GtLRequirementKind >> coverageLabelIn: aCoverage [
	^ kindName
]

{ #category : 'coverage' }
GtLRequirementKind >> coverageObject [
	^ self
]

{ #category : 'coverage' }
GtLRequirementKind >> coverageResultIn: aCoverage [
	^ aCoverage countsOf: self
]

{ #category : 'coverage' }
GtLRequirementKind >> coverageTitleIn: aCoverage [
	^ requirements size printString , ' entries'
]

{ #category : 'views' }
GtLRequirementKind >> gtRequirementsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Requirements';
		priority: 5;
		question: 'Which requirements of this kind are there, with their titles?';
		items: [ requirements asArray ];
		column: 'Id'
			text: [ :each | each id ]
			width: 260;
		column: 'Title' text: [ :each | each title ifNil: [ '' ] ]
]

{ #category : 'accessing' }
GtLRequirementKind >> kindName [
	^ kindName
]

{ #category : 'printing' }
GtLRequirementKind >> printOn: aStream [
	aStream
		nextPutAll: kindName;
		nextPutAll: ' (';
		print: requirements size;
		nextPutAll: ')'
]

{ #category : 'accessing' }
GtLRequirementKind >> requirements [
	"My top-level entries: a member of a group is shown below its group."

	^ requirements
]

{ #category : 'initialization' }
GtLRequirementKind >> setKindName: aName requirements: theRequirements [
	kindName := aName.
	requirements := theRequirements
]
