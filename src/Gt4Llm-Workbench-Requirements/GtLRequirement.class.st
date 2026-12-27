"
I am one requirement of a {{gtClass:GtLRequirementCatalog}}: what the workbench must do, by its id.

My id is the catalog's namespace, a slash and the entry, such as agent-workbench/request-12.1; its kind (request, rule, client) is the part before the last dash ({{gtMethod:GtLRequirement>>#kindName}}), and a dot makes me a member of a group (client-6.4 of client-6). From the catalog's data file I get a title, a text and an optional verdict, such as 'partly met: …', when examples name me but do not prove all of me. Without the data file I have my id only. My Text view shows me.
"
Class {
	#name : 'GtLRequirement',
	#superclass : 'Object',
	#instVars : [
		'id',
		'title',
		'text',
		'verdict'
	],
	#category : 'Gt4Llm-Workbench-Requirements-Model',
	#package : 'Gt4Llm-Workbench-Requirements',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLRequirement class >> id: anId [
	^ self new
		setId: anId
		title: nil
		text: nil
		verdict: nil
]

{ #category : 'instance creation' }
GtLRequirement class >> id: anId title: aTitle text: aText verdict: aVerdict [
	^ self new
		setId: anId
		title: aTitle
		text: aText
		verdict: aVerdict
]

{ #category : 'coverage' }
GtLRequirement >> coverageChildrenIn: aCoverage [
	^ (aCoverage catalog membersOf: self) , (aCoverage examplesFor: self)
]

{ #category : 'coverage' }
GtLRequirement >> coverageLabelIn: aCoverage [
	^ self localIdIn: aCoverage catalog
]

{ #category : 'coverage' }
GtLRequirement >> coverageObject [
	^ self
]

{ #category : 'coverage' }
GtLRequirement >> coverageResultIn: aCoverage [
	^ aCoverage verdictOf: self
]

{ #category : 'coverage' }
GtLRequirement >> coverageTitleIn: aCoverage [
	^ title ifNil: [ 'text not loaded' ]
]

{ #category : 'views' }
GtLRequirement >> gtTextFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Text';
		priority: 10;
		text: [ String
				streamContents: [ :aStream | 
					aStream
						nextPutAll: id;
						cr.
					title
						ifNotNil: [ aStream
								nextPutAll: title;
								cr ].
					aStream
						cr;
						nextPutAll: (text
								ifNil: [ 'The text is in the data file of the catalog, which is not loaded.' ]).
					verdict
						ifNotNil: [ aStream
								cr;
								cr;
								nextPutAll: verdict ] ] ]
]

{ #category : 'accessing' }
GtLRequirement >> hasText [
	^ text notNil
]

{ #category : 'accessing' }
GtLRequirement >> id [
	^ id
]

{ #category : 'accessing' }
GtLRequirement >> kindName [
	"The kind of requirement, from the id: request, rule, client."

	| aLocalId |
	aLocalId := id copyAfter: $/.
	^ (aLocalId includes: $-)
		ifTrue: [ aLocalId copyUpToLast: $- ]
		ifFalse: [ aLocalId ]
]

{ #category : 'accessing' }
GtLRequirement >> localIdIn: aCatalog [
	^ (id beginsWith: aCatalog idPrefix)
		ifTrue: [ id allButFirst: aCatalog idPrefix size ]
		ifFalse: [ id ]
]

{ #category : 'printing' }
GtLRequirement >> printOn: aStream [
	aStream nextPutAll: id.
	title ifNotNil: [ aStream nextPutAll: ' ' , title ]
]

{ #category : 'initialization' }
GtLRequirement >> setId: anId title: aTitle text: aText verdict: aVerdict [
	id := anId.
	title := aTitle.
	text := aText.
	verdict := aVerdict
]

{ #category : 'accessing' }
GtLRequirement >> text [
	^ text
]

{ #category : 'accessing' }
GtLRequirement >> title [
	^ title
]

{ #category : 'accessing' }
GtLRequirement >> verdict [
	"A text such as 'partly met: …' when examples name me but do not prove me whole."

	^ verdict
]
