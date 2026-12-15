"
I am one kind of requirement in a coverage (request, rule, client) with its top-level entries; a group lists its members below it. The Requirements view shows me with the counts of my requirements.
"
Class {
	#name : 'GtLRequirementSource',
	#superclass : 'Object',
	#instVars : [
		'name',
		'requirements'
	],
	#category : 'Gt4Llm-Workbench-Requirements',
	#package : 'Gt4Llm-Workbench-Requirements'
}

{ #category : 'instance creation' }
GtLRequirementSource class >> name: aName requirements: theRequirements [
	^ self new setName: aName requirements: theRequirements
]

{ #category : 'coverage' }
GtLRequirementSource >> coverageChildrenIn: aCoverage [
	^ requirements
]

{ #category : 'coverage' }
GtLRequirementSource >> coverageLabelIn: aCoverage [
	^ name
]

{ #category : 'coverage' }
GtLRequirementSource >> coverageObject [
	^ self
]

{ #category : 'coverage' }
GtLRequirementSource >> coverageResultIn: aCoverage [
	^ aCoverage countsOf: self
]

{ #category : 'coverage' }
GtLRequirementSource >> coverageTitleIn: aCoverage [
	^ requirements size printString , ' entries'
]

{ #category : 'accessing' }
GtLRequirementSource >> name [
	^ name
]

{ #category : 'printing' }
GtLRequirementSource >> printOn: aStream [
	aStream
		nextPutAll: name;
		nextPutAll: ' (';
		print: requirements size;
		nextPutAll: ')'
]

{ #category : 'accessing' }
GtLRequirementSource >> requirements [
	"My top-level entries: a member of a group is shown below its group."

	^ requirements
]

{ #category : 'initialization' }
GtLRequirementSource >> setName: aName requirements: theRequirements [
	name := aName.
	requirements := theRequirements
]
