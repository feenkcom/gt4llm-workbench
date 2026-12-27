"
I am a section of the New session form that an agent kind gives for its own settings, so that the form ({{gtClass:GtLWorkSessionRequestElement}}) names no agent.

An agent kind answers its sections from {{gtMethod:GtLAgentKind>>#formSectionsFor:}} (a coding agent gives its setup and its Model, {{gtMethod:GtLCodingAgentKind>>#formSectionsFor:}}); the form shows them after the Image section and builds them again when the agent changes. Each section has an id, a title, the element it shows, the field element that the form refreshes from the request after each change, and a block that sums up the request in the one line of the section's header ({{gtMethod:GtLAgentFormSection>>#summaryIn:}}). Build me with {{gtMethod:GtLAgentFormSection class>>#id:title:content:field:summary:}}.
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
