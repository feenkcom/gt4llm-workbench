"
I am one section of the New session form ({{gtClass:GtLWorkSessionRequestElement}}): its id and title, the element it shows, the field the form refreshes from the request, and how its header sums up the request in one line.

The form keeps one list of us. Its own sections (Image, Agent folder, MCP servers, Instructions, Folder name) each show one field that sums itself up ({{gtMethod:GtLFormSection class>>#id:title:field:}}). After Image come the sections of the request's agent, which its kind gives, so that the form names no agent ({{gtMethod:GtLAgentKind>>#formSectionsFor:}}); a coding agent gives two sections that share one field, its setup and its Model ({{gtMethod:GtLCodingAgentKind>>#formSectionsFor:}}, built with {{gtMethod:GtLFormSection class>>#id:title:content:field:summary:}}). The form builds the expander and the header label I keep ({{gtMethod:GtLFormSection>>#expander:summaryLabel:}}) and, after each change, sets my line ({{gtMethod:GtLFormSection>>#updateSummaryIn:}}).
"
Class {
	#name : 'GtLFormSection',
	#superclass : 'Object',
	#instVars : [
		'id',
		'title',
		'content',
		'field',
		'summaryBlock',
		'expander',
		'summaryLabel'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLFormSection class >> id: anId title: aString content: anElement field: aFieldElement summary: aBlock [
	^ self new
		setId: anId
		title: aString
		content: anElement
		field: aFieldElement
		summary: aBlock
]

{ #category : 'instance creation' }
GtLFormSection class >> id: anId title: aString field: aFieldElement [
	"A section of the form's own: it shows its field and asks it for its line (GtLRequestFieldElement>>#summaryIn:)."

	^ self
		id: anId
		title: aString
		content: aFieldElement
		field: aFieldElement
		summary: [ :aRequest | aFieldElement summaryIn: aRequest ]
]

{ #category : 'accessing' }
GtLFormSection >> content [
	^ content
]

{ #category : 'accessing' }
GtLFormSection >> expander [
	"The expander the form shows me in, once it built it."

	^ expander
]

{ #category : 'accessing' }
GtLFormSection >> expander: anExpander summaryLabel: aLabel [
	expander := anExpander.
	summaryLabel := aLabel
]

{ #category : 'accessing' }
GtLFormSection >> field [
	^ field
]

{ #category : 'accessing' }
GtLFormSection >> id [
	^ id
]

{ #category : 'testing' }
GtLFormSection >> isExpanded [
	^ expander isExpanded
]

{ #category : 'printing' }
GtLFormSection >> printOn: aStream [
	aStream
		nextPutAll: 'Form section ';
		nextPutAll: title
]

{ #category : 'initialization' }
GtLFormSection >> setId: anId title: aString content: anElement field: aFieldElement summary: aBlock [
	id := anId.
	title := aString.
	content := anElement.
	field := aFieldElement.
	summaryBlock := aBlock
]

{ #category : 'accessing' }
GtLFormSection >> summaryIn: aRequest [
	^ summaryBlock value: aRequest
]

{ #category : 'accessing' }
GtLFormSection >> summaryLabel [
	^ summaryLabel
]

{ #category : 'accessing' }
GtLFormSection >> title [
	^ title
]

{ #category : 'updating' }
GtLFormSection >> updateSummaryIn: aRequest [
	summaryLabel text: (self summaryIn: aRequest)
]
