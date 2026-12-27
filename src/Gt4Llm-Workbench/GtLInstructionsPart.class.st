"
I am the instructions of an agent folder: the text of its instructions file (CLAUDE.md for Claude Code, AGENTS.md for Codex).

My text may come from a Lepiter page named by its title ({{gtClass:GtLInstructionsPage}}): the spec ({{gtClass:GtLWorkSessionSpec}}) records the page's text at Create, and every start and Refresh configuration reads the page again ({{gtMethod:GtLInstructionsPart>>#resolvedIn:}}). While the Lepiter database has no page of that title, my own text is used; the request can create the page from it, so that the user edits the instructions in Lepiter from then on ({{gtMethod:GtLWorkSessionRequest>>#createInstructionsPage}}).

The file holds my text, then the list of the Lepiter pages the text links to as [[Page title]], which the agent reads with the getLepiterPageContents tool of the image's MCP server ({{gtMethod:GtLInstructionsPart>>#fileText}}, my Instructions file view). I am written before the other parts, so a kind that writes rules as sections of the instructions file (Codex) appends them to my text. In an existing agent folder whose instructions file is the user's own, that file is kept as it is and I am not written; the New session form notes it.
"
Class {
	#name : 'GtLInstructionsPart',
	#superclass : 'GtLAgentConfigurationPart',
	#instVars : [
		'text',
		'pageTitle'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLInstructionsPart class >> jsonType [
	^ 'instructions'
]

{ #category : 'instance creation' }
GtLInstructionsPart class >> pageTitled: aTitle text: aString [
	^ self new
		pageTitle: aTitle;
		text: aString

]

{ #category : 'instance creation' }
GtLInstructionsPart class >> text: aString [
	^ self new text: aString
]

{ #category : 'accessing' }
GtLInstructionsPart >> fileText [
	"What the instructions file holds, with the file's line ends: my text, then the linked pages by title, which the agent reads in the image."

	^ (String
		streamContents: [ :aStream | 
			aStream nextPutAll: (text ifNil: [ '' ]).
			self linkedPageTitles
				ifNotEmpty: [ :theTitles | 
					aStream
						lf;
						lf;
						nextPutAll: '# Lepiter pages';
						lf;
						lf;
						nextPutAll: 'The instructions name Lepiter pages as [[Page title]]. Read them with the `getLepiterPageContents` tool of the image''s MCP server:';
						lf;
						lf.
					theTitles
						do: [ :each | 
							aStream
								nextPutAll: '- ';
								nextPutAll: each;
								lf ] ] ]) withUnixLineEndings

]

{ #category : 'views' }
GtLInstructionsPart >> gtInstructionsFileFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Instructions file';
		priority: 5;
		question: 'What does the agent read in its instructions file?';
		text: [ self fileText ]

]

{ #category : 'testing' }
GtLInstructionsPart >> hasPage [
	^ pageTitle notNil

]

{ #category : 'testing' }
GtLInstructionsPart >> isEmpty [
	^ pageTitle isNil and: [ text isEmptyOrNil ]

]

{ #category : 'testing' }
GtLInstructionsPart >> isInstructions [
	^ true
]

{ #category : 'accessing' }
GtLInstructionsPart >> label [
	^ pageTitle
		ifNil: [ 'Instructions (' , text lines size printString , ' lines)' ]
		ifNotNil: [ :aTitle | 'Instructions (page ' , aTitle , ')' ]

]

{ #category : 'accessing' }
GtLInstructionsPart >> linkedPageTitles [
	"The titles of the [[Page title]] links of my text, each once, in their order; an alias after | is not part of the title."

	| theTitles aStream |
	theTitles := OrderedCollection new.
	aStream := (text ifNil: [ '' ]) readStream.
	[ aStream upToAll: '[['.
	aStream atEnd ]
		whileFalse: [ | aTitle |
			aTitle := ((aStream upToAll: ']]') copyUpTo: $|) trimBoth.
			aTitle ifNotEmpty: [ theTitles addIfNotPresent: aTitle ] ].
	^ theTitles asArray

]

{ #category : 'validating' }
GtLInstructionsPart >> notesFor: aRequest [
	^ (super notesFor: aRequest) , (self ownInstructionsFileNotesFor: aRequest)
]

{ #category : 'accessing' }
GtLInstructionsPart >> pageIn: aDatabase [
	^ pageTitle ifNotNil: [ :aTitle | GtLInstructionsPage title: aTitle database: aDatabase ]

]

{ #category : 'accessing' }
GtLInstructionsPart >> pageTitle [
	^ pageTitle

]

{ #category : 'accessing' }
GtLInstructionsPart >> pageTitle: aString [
	pageTitle := (aString isNil or: [ aString isAllSeparators ])
			ifTrue: [ nil ]
			ifFalse: [ aString trimBoth ]

]

{ #category : 'spec' }
GtLInstructionsPart >> readSpecParameters: aDictionary [
	pageTitle := aDictionary at: 'page' ifAbsent: [ nil ].
	text := aDictionary at: 'text' ifAbsent: [ '' ]

]

{ #category : 'resolving' }
GtLInstructionsPart >> resolvedIn: aDatabase [
	"A copy with the text of my page when the database has it; otherwise I keep my text."

	^ (self pageIn: aDatabase)
		ifNil: [ self ]
		ifNotNil: [ :aPage | aPage exists
			ifTrue: [ self class pageTitled: pageTitle text: aPage text ]
			ifFalse: [ self ] ]

]

{ #category : 'accessing' }
GtLInstructionsPart >> text [
	^ text
]

{ #category : 'accessing' }
GtLInstructionsPart >> text: aString [
	text := aString
]

{ #category : 'spec' }
GtLInstructionsPart >> writeSpecParametersTo: aDictionary [
	pageTitle ifNotNil: [ :aTitle | aDictionary at: 'page' put: aTitle ].
	aDictionary at: 'text' put: text

]

{ #category : 'writing' }
GtLInstructionsPart >> writeTo: anAgentFolder for: anAgentKind [
	^ anAgentFolder writeOwnedFile: anAgentKind instructionsFileName contents: self fileText

]
