"
I am a section of the New session form that an agent kind gives for its own settings (GtLAgentKind>>#formSectionsFor:): its id and title, the element it shows, the field element that refreshes from the request, and how its header sums up the request in one line. The form places me after the Image section and knows no agent by name.
"
Class {
	#name : 'GtLAgentFormSection',
	#superclass : 'Object',
	#instVars : [
		'id',
		'title',
		'content',
		'field',
		'summaryBlock'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLAgentFormSection class >> id: anId title: aString content: anElement field: aFieldElement summary: aBlock [
	^ self new
		setId: anId
		title: aString
		content: anElement
		field: aFieldElement
		summary: aBlock
]

{ #category : 'accessing' }
GtLAgentFormSection >> content [
	^ content
]

{ #category : 'accessing' }
GtLAgentFormSection >> field [
	^ field
]

{ #category : 'accessing' }
GtLAgentFormSection >> id [
	^ id
]

{ #category : 'printing' }
GtLAgentFormSection >> printOn: aStream [
	aStream
		nextPutAll: 'Form section ';
		nextPutAll: title
]

{ #category : 'initialization' }
GtLAgentFormSection >> setId: anId title: aString content: anElement field: aFieldElement summary: aBlock [
	id := anId.
	title := aString.
	content := anElement.
	field := aFieldElement.
	summaryBlock := aBlock
]

{ #category : 'accessing' }
GtLAgentFormSection >> summaryIn: aRequest [
	^ summaryBlock value: aRequest
]

{ #category : 'accessing' }
GtLAgentFormSection >> title [
	^ title
]
