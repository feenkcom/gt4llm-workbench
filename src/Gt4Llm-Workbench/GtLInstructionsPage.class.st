"
I am the Lepiter page that a work session's instructions come from, found by its title.

I look the title up in the workbench's Lepiter database ({{gtMethod:GtLWorkbench>>#lepiterDatabase}}, by default the current logical database). My {{gtMethod:GtLInstructionsPage>>#text}} is the page's text, which becomes the instructions file of the agent folder ({{gtClass:GtLInstructionsPart}}); my Linked pages view lists the pages it links to as [[Page title]] and whether this image has them. {{gtMethod:GtLInstructionsPage>>#createWithText:}} creates a missing page from a text, one snippet per paragraph, in the primary database of a logical database.

{{gtClass:GtLLepiterSkillPart}} reads its page and the pages it links to through me too.
"
Class {
	#name : 'GtLInstructionsPage',
	#superclass : 'Object',
	#instVars : [
		'title',
		'database'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLInstructionsPage class >> title: aString database: aDatabase [
	^ self new setTitle: aString database: aDatabase

]

{ #category : 'actions' }
GtLInstructionsPage >> createWithText: aString [
	"One text snippet per paragraph, so the page reads as the instructions file does."

	| aPage |
	aPage := LePage named: title.
	(self paragraphsOf: aString)
		do: [ :each | aPage addSnippet: (LeTextSnippet string: each) ].
	self primaryDatabase addPage: aPage.
	^ aPage

]

{ #category : 'accessing' }
GtLInstructionsPage >> databaseName [
	^ self page ifNil: [ '' ] ifNotNil: [ :aPage | self nameOf: aPage database ]

]

{ #category : 'testing' }
GtLInstructionsPage >> exists [
	^ self page notNil

]

{ #category : 'views' }
GtLInstructionsPage >> gtLinkedPagesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Linked pages';
		priority: 10;
		question: 'Which pages does the page link to, and does this image have them?';
		items: [ self linkedPageTitles ];
		column: 'Title' text: [ :each | each ];
		column: 'Found in'
			text: [ :each | (self linkedPageNamed: each) ifNil: [ 'not found' ] ifNotNil: [ :aPage | self nameOf: aPage database ] ];
		send: [ :each | self linkedPageNamed: each ]

]

{ #category : 'accessing' }
GtLInstructionsPage >> linkedPageNamed: aTitle [
	^ database pageNamed: aTitle ifAbsent: [ nil ]

]

{ #category : 'accessing' }
GtLInstructionsPage >> linkedPageTitles [
	^ self exists
		ifTrue: [ (GtLInstructionsPart text: self text) linkedPageTitles ]
		ifFalse: [ #() ]

]

{ #category : 'private' }
GtLInstructionsPage >> nameOf: aDatabase [
	^ aDatabase databaseName ifNil: [ 'an unnamed Lepiter database' ]

]

{ #category : 'accessing' }
GtLInstructionsPage >> page [
	^ database pageNamed: title ifAbsent: [ nil ]

]

{ #category : 'private' }
GtLInstructionsPage >> paragraphsOf: aString [
	| theParagraphs aParagraph |
	theParagraphs := OrderedCollection new.
	aParagraph := OrderedCollection new.
	aString lines
		do: [ :aLine | 
			aLine isAllSeparators
				ifTrue: [ aParagraph ifNotEmpty: [ theParagraphs add: (String lf join: aParagraph) ].
					aParagraph := OrderedCollection new ]
				ifFalse: [ aParagraph add: aLine ] ].
	aParagraph ifNotEmpty: [ theParagraphs add: (String lf join: aParagraph) ].
	^ theParagraphs

]

{ #category : 'accessing' }
GtLInstructionsPage >> primaryDatabase [
	"A new page goes to the primary database of a logical database: the user's default one."

	^ database isLogicalDatabase
		ifTrue: [ database primaryDB ]
		ifFalse: [ database ]
]

{ #category : 'accessing' }
GtLInstructionsPage >> primaryDatabaseName [
	^ self nameOf: self primaryDatabase

]

{ #category : 'printing' }
GtLInstructionsPage >> printOn: aStream [
	aStream
		nextPutAll: 'Instructions page ';
		print: title.
	self exists ifFalse: [ aStream nextPutAll: ' (not found)' ]

]

{ #category : 'initialization' }
GtLInstructionsPage >> setTitle: aString database: aDatabase [
	title := aString.
	database := aDatabase

]

{ #category : 'accessing' }
GtLInstructionsPage >> text [
	^ (GtLLepiterContentExporter new
		startHeaderLevel: 0;
		page: self page;
		export) trimRight

]

{ #category : 'accessing' }
GtLInstructionsPage >> title [
	^ title

]
