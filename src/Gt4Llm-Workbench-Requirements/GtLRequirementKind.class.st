"
I am one kind of requirement in a coverage (request, rule, client) with its top-level entries; a group lists its members below it. The Requirements view shows me with the counts of my requirements.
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
