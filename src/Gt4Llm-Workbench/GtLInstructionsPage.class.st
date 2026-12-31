"
I am the Lepiter page that a work session's instructions come from, found by its title.

I look the title up in the workbench's Lepiter database ({{gtMethod:GtLWorkbench>>#lepiterDatabase}}, by default the current logical database). My {{gtMethod:GtLInstructionsPage>>#text}} is the page's text, its snippets in reading order as one Markdown document, one blank line between two of them at any depth ({{gtClass:GtLLepiterContentExporter}}), which becomes the instructions file of the agent folder ({{gtClass:GtLInstructionsPart}}); my Text view shows it, and my Linked pages view lists the pages it links to as [[Page title]] and whether this image has them. {{gtMethod:GtLInstructionsPage>>#createWithText:}} creates a missing page from a text, one snippet per paragraph, the paragraphs of a section nested under its heading as in the workbench's pages, in the primary database of a logical database. The paragraphs of a text are mine to tell ({{gtMethod:GtLInstructionsPage>>#paragraphsOf:}}): a blank line ends one, except inside a fenced code block, and a heading is a paragraph of its own. A heading is what Lepiter parses as one ({{gtMethod:GtLInstructionsPage class>>#headingLevelOf:}}), also #1 or #word, the rule the workbench's layout check reads a page's snippets by too; the exporter writes such a heading as # 1, so that text does not come back as given ({{gtMethod:GtLWorkbenchInstructionsExamples>>#aLineLepiterReadsAsAHeadingIsAHeadingOfThePage}}).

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

{ #category : 'parsing' }
GtLInstructionsPage class >> headingLevelOf: aString [
	"The level of the heading aString starts with as Lepiter parses it, 0 when it starts with none: a LeHeaderNode first, so also #1 or #word, which Lepiter reads as headings and the exporter writes as # 1 or # word. The one rule of headings for a text a page is created from (createWithText:) and for the snippets of a page (GtLPageLayoutCheck)."

	| theParts |
	theParts := (LeParser parseWithErrors: aString) parts.
	^ (theParts notEmpty and: [ theParts first isKindOf: LeHeaderNode ])
		ifTrue: [ theParts first numberSigns size ]
		ifFalse: [ 0 ]
]

{ #category : 'instance creation' }
GtLInstructionsPage class >> title: aString database: aDatabase [
	^ self new setTitle: aString database: aDatabase

]

{ #category : 'actions' }
GtLInstructionsPage >> createWithText: aString [
	"One text snippet per paragraph (paragraphsOf:), the paragraphs of a section as the children of its heading, a sub-heading nested under its heading the same way, so the page reads as the instructions file does."

	| aPage theHeadings |
	aPage := LePage named: title.
	theHeadings := OrderedCollection new.
	(self paragraphsOf: aString)
		do: [ :each | 
			| aSnippet aLevel |
			aSnippet := LeTextSnippet string: each.
			aLevel := self class headingLevelOf: each.
			aLevel > 0
				ifTrue: [ [ theHeadings notEmpty and: [ theHeadings last key >= aLevel ] ]
						whileTrue: [ theHeadings removeLast ] ].
			(theHeadings isEmpty ifTrue: [ aPage ] ifFalse: [ theHeadings last value ])
				addSnippet: aSnippet.
			aLevel > 0 ifTrue: [ theHeadings add: aLevel -> aSnippet ] ].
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

{ #category : 'views' }
GtLInstructionsPage >> gtTextFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Text';
		priority: 5;
		question: 'Which Markdown text does the agent folder get from the page?';
		text: [ self exists
				ifTrue: [ self text ]
				ifFalse: [ 'No page titled ' , title printString , ' in the Lepiter database' ] ]
]

{ #category : 'private' }
GtLInstructionsPage >> isFenceLine: aLine [
	^ aLine trimLeft beginsWith: '```'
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
	"The paragraphs of a text, as the page created from it has its snippets: a blank line ends a paragraph, except inside a fenced code block, which stays whole; a heading is a paragraph of its own, also when text follows it on the next line."

	| theParagraphs aParagraph isInFence endParagraph |
	theParagraphs := OrderedCollection new.
	aParagraph := OrderedCollection new.
	isInFence := false.
	endParagraph := [ aParagraph
			ifNotEmpty: [ theParagraphs add: (String lf join: aParagraph) ].
		aParagraph := OrderedCollection new ].
	aString lines
		do: [ :aLine | 
			isInFence
				ifTrue: [ aParagraph add: aLine.
					(self isFenceLine: aLine) ifTrue: [ isInFence := false ] ]
				ifFalse: [ aLine isAllSeparators
						ifTrue: [ endParagraph value ]
						ifFalse: [ (self class headingLevelOf: aLine) > 0
								ifTrue: [ endParagraph value.
									aParagraph add: aLine.
									endParagraph value ]
								ifFalse: [ aParagraph add: aLine.
									(self isFenceLine: aLine) ifTrue: [ isInFence := true ] ] ] ] ].
	endParagraph value.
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
