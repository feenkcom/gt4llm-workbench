"
I am a conversation that an agent kept in its own store, outside any work session, for a new work session to continue.

I hold its id, title, transcript, the folder it ran in as its records name it (and whether that folder is gone) and when it changed.

A conversation store ({{gtClass:GtLAgentConversationStore}}) lists me; the request takes me as its choice ({{gtMethod:GtLWorkSessionRequest>>#continueConversation:}}), and {{gtMethod:GtLConversationToContinue>>#problemsFor:}} says what stops it: a work session of the workbench has me already (continue it there), the request's agent cannot continue me, or my transcript is gone. Create brings me into the new agent folder through the agent kind ({{gtMethod:GtLAgentKind>>#importConversation:into:}}), and the continued conversation keeps a copy of me as its origin, with how and when I was brought in.

I am persisted as a typed record of the role conversationOrigin ({{gtClass:GtLTypedRecord}}); my paths are text, resolved in the workbench's file system. There is one subclass per agent's store: {{gtClass:GtLClaudeConversationToContinue}} and {{gtClass:GtLCodexConversationToContinue}}.
"
Class {
	#name : 'GtLConversationToContinue',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'conversationId',
		'title',
		'transfer',
		'transferredAt',
		'layout',
		'keepsOriginalTranscript',
		'transcript',
		'directory',
		'updatedAt',
		'recordedFolderExists'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLConversationToContinue class >> isAbstract [
	^ self == GtLConversationToContinue
]

{ #category : 'testing' }
GtLConversationToContinue class >> isConversationId: aString [
	^ aString notEmpty
		and: [ aString
				allSatisfy: [ :each | (each isAlphaNumeric and: [ each asInteger < 128 ]) or: [ each = $- ] ] ]
]

{ #category : 'persistence' }
GtLConversationToContinue class >> jsonRole [
	^ #conversationOrigin
]

{ #category : 'accessing' }
GtLConversationToContinue >> agentKindType [
	"The jsonType of the agent kind that can bring me into a work session."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLConversationToContinue >> agentName [
	^ self subclassResponsibility
]

{ #category : 'validating' }
GtLConversationToContinue >> aliveRunTextOf: aWorkSession for: aRequest [
	"Empty when the owner's agent run ended; else it says the run is alive, and why the request's agent then refuses, when it does (GtLAgentKind>>heldConversationRefusal)."

	aWorkSession agent isRunAlive ifFalse: [ ^ '' ].
	^ ', and its agent run is alive'
		, ((aRequest draftSpec agentKind
				ifNotNil: [ :aKind | aKind heldConversationRefusal ])
				ifNil: [ '' ]
				ifNotNil: [ :aReason | ' (' , aReason , ')' ])
]

{ #category : 'accessing' }
GtLConversationToContinue >> conversationId [
	^ conversationId
]

{ #category : 'accessing' }
GtLConversationToContinue >> directory [
	"The folder the conversation recorded as its cwd, as text; nil when no record names one."

	^ directory
]

{ #category : 'accessing' }
GtLConversationToContinue >> fileAt: aPath [
	^ layout ifNil: [ aPath asFileReference ] ifNotNil: [ layout fileAt: aPath ]
]

{ #category : 'printing' }
GtLConversationToContinue >> formText [
	^ self summaryText , ' · folder ' , self recordedFolderText
]

{ #category : 'views' }
GtLConversationToContinue >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		priority: 1;
		question: 'Which conversation is this, where is its original transcript, did its recorded folder go, and how did it come into a work session?';
		items: [ self overviewRows ];
		column: 'What'
			text: [ :each | each label ]
			width: 150;
		column: 'Value' text: [ :each | each text ifNil: [ '' ] ];
		send: [ :each | each object ]
]

{ #category : 'testing' }
GtLConversationToContinue >> isBroughtIn [
	^ transfer notNil
]

{ #category : 'testing' }
GtLConversationToContinue >> isContinuedBy: anAgentKind [
	^ anAgentKind class jsonType = self agentKindType
]

{ #category : 'testing' }
GtLConversationToContinue >> isRecordedFolderDeleted [
	^ recordedFolderExists = false
]

{ #category : 'copying' }
GtLConversationToContinue >> keepingOriginalTranscript: aBoolean [
	^ self specCopy
		setKeepsOriginalTranscript: aBoolean;
		layout: layout;
		yourself
]

{ #category : 'accessing' }
GtLConversationToContinue >> keepsOriginalTranscript [
	"Whether Create leaves the other transcripts of the conversation as they are, where it would set them aside (GtLWorkSessionRequest>>#keepsOriginalTranscript:)."

	^ keepsOriginalTranscript = true
]

{ #category : 'accessing' }
GtLConversationToContinue >> label [
	^ 'Conversation'
]

{ #category : 'accessing' }
GtLConversationToContinue >> layout: aLayout [
	"The workbench's file system, in which my paths are resolved; it is not persisted."

	layout := aLayout
]

{ #category : 'testing' }
GtLConversationToContinue >> matches: aString [
	"Whether a search for aString finds me: in my title, my id or the folder I recorded, in any case."

	^ aString isEmpty
		or: [ (self title includesSubstring: aString caseSensitive: false)
				or: [ ((conversationId ifNil: [ '' ])
						includesSubstring: aString
						caseSensitive: false)
						or: [ directory notNil
								and: [ directory includesSubstring: aString caseSensitive: false ] ] ] ]
]

{ #category : 'reading' }
GtLConversationToContinue >> noteRecordedFolderIn: aLayout [
	layout := aLayout.
	recordedFolderExists := directory
			ifNotNil: [ (aLayout fileAt: directory) exists ]
]

{ #category : 'validating' }
GtLConversationToContinue >> notesFor: aRequest [
	^ #()
]

{ #category : 'testing' }
GtLConversationToContinue >> offersToKeepOtherTranscriptsIn: aRequest [
	"Whether Create may set aside other copies of me that the agent could show instead, so that the form offers to keep them (GtLWorkSessionRequest>>#keepsOriginalTranscript:)."

	^ false
]

{ #category : 'views' }
GtLConversationToContinue >> overviewRows [
	^ {GtLWorkSessionOverviewRow
			label: 'Conversation id'
			text: conversationId
			object: [ conversationId ].
		GtLWorkSessionOverviewRow
			label: 'Title'
			text: self title
			object: [ self title ].
		GtLWorkSessionOverviewRow
			label: 'Brought in'
			text: self transferText
			object: [ transferredAt ]}
]

{ #category : 'accessing' }
GtLConversationToContinue >> ownerIn: aWorkbench [
	"The work session of aWorkbench that has this conversation already, or nil."

	^ aWorkbench workSessions
		detect: [ :each | each hasConversationWithId: conversationId ]
		ifNone: [ nil ]
]

{ #category : 'printing' }
GtLConversationToContinue >> printOn: aStream [
	aStream nextPutAll: self summaryText.
	directory
		ifNotNil: [ aStream
				nextPutAll: ', recorded in ';
				nextPutAll: self recordedFolderText ]
]

{ #category : 'validating' }
GtLConversationToContinue >> problemsFor: aRequest [
	| theProblems |
	theProblems := OrderedCollection new.
	(self ownerIn: aRequest workbench)
		ifNotNil: [ :aWorkSession | 
			theProblems
				add: 'the work session ' , aWorkSession name , ' has this conversation'
						, (self aliveRunTextOf: aWorkSession for: aRequest) , ': continue it in '
						, aWorkSession name ].
	aRequest draftSpec agentKind
		ifNil: [ theProblems add: 'continuing a conversation needs an agent' ]
		ifNotNil: [ :aKind | 
			(aKind canContinue: self)
				ifFalse: [ theProblems
						add: aKind label , ' cannot continue a conversation of ' , self agentName ] ].
	theProblems addAll: (self transcriptProblemsIn: aRequest workbench layout).
	^ theProblems asArray
]

{ #category : 'converting' }
GtLConversationToContinue >> readSpecParameters: aDictionary [
	"A value of the wrong kind, as a hand edit or another writer may leave, makes the record unreadable: it is kept verbatim with the reason (GtLRecordTypes>>recordFrom:role:)."

	conversationId := self string: 'conversationId' in: aDictionary.
	title := self string: 'title' in: aDictionary.
	transfer := (self string: 'transfer' in: aDictionary)
			ifNotNil: [ :aString | aString asSymbol ].
	transferredAt := self time: 'at' in: aDictionary.
	keepsOriginalTranscript := self
			boolean: 'keepsOriginalTranscript'
			in: aDictionary
]

{ #category : 'converting' }
GtLConversationToContinue >> readTranscriptAndFolderFrom: aDictionary [
	transcript := self string: 'transcript' in: aDictionary.
	directory := self string: 'directory' in: aDictionary.
	updatedAt := self time: 'updatedAt' in: aDictionary.
	recordedFolderExists := (self boolean: 'recordedFolderDeleted' in: aDictionary)
			ifNotNil: [ :aBoolean | aBoolean not ]
]

{ #category : 'printing' }
GtLConversationToContinue >> recordedFolderStateText [
	"Whether the recorded folder is still there, as the list found it."

	directory ifNil: [ ^ 'no folder recorded' ].
	recordedFolderExists ifNil: [ ^ 'folder not checked' ].
	^ recordedFolderExists
		ifTrue: [ 'folder exists' ]
		ifFalse: [ 'folder deleted' ]
]

{ #category : 'printing' }
GtLConversationToContinue >> recordedFolderText [
	"The recorded folder with its state, in the words of the form's list (recordedFolderStateText)."

	directory ifNil: [ ^ self recordedFolderStateText ].
	recordedFolderExists ifNil: [ ^ directory ].
	^ directory , ' (' , self recordedFolderStateText , ')'
]

{ #category : 'initialization' }
GtLConversationToContinue >> setId: anId title: aTitle [
	conversationId := anId.
	title := aTitle
]

{ #category : 'initialization' }
GtLConversationToContinue >> setId: anId title: aTitle transcript: aTranscriptPath directory: aDirectoryPath updatedAt: aDateAndTime [
	self setId: anId title: aTitle.
	transcript := aTranscriptPath.
	directory := aDirectoryPath.
	updatedAt := aDateAndTime
]

{ #category : 'initialization' }
GtLConversationToContinue >> setKeepsOriginalTranscript: aBoolean [
	keepsOriginalTranscript := aBoolean
]

{ #category : 'initialization' }
GtLConversationToContinue >> setTransfer: aSymbol at: aDateAndTime [
	transfer := aSymbol.
	transferredAt := aDateAndTime
]

{ #category : 'printing' }
GtLConversationToContinue >> summaryText [
	^ (self title ifEmpty: [ 'untitled' ]) , ' ('
		, (conversationId ifNil: [ 'no id' ]) , ')'
]

{ #category : 'accessing' }
GtLConversationToContinue >> title [
	^ title ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLConversationToContinue >> transcript [
	^ transcript
]

{ #category : 'accessing' }
GtLConversationToContinue >> transcriptFileIn: aLayout [
	^ transcript ifNotNil: [ aLayout fileAt: transcript ]
]

{ #category : 'validating' }
GtLConversationToContinue >> transcriptProblemsIn: aLayout [
	^ #()
]

{ #category : 'accessing' }
GtLConversationToContinue >> transfer [
	"How the conversation came into the agent folder (#copied, or #inPlace when it was there already); nil until Create brought it."

	^ transfer
]

{ #category : 'printing' }
GtLConversationToContinue >> transferText [
	transfer ifNil: [ ^ 'not brought into a work session yet' ].
	^ (transfer = #inPlace
		ifTrue: [ 'continued where it was' ]
		ifFalse: [ 'copied' ])
		, (transferredAt ifNil: [ '' ] ifNotNil: [ :aTime | ' at ' , aTime printString ])
]

{ #category : 'copying' }
GtLConversationToContinue >> transferred: aSymbol at: aDateAndTime [
	^ self specCopy
		setTransfer: aSymbol at: aDateAndTime;
		layout: layout;
		yourself
]

{ #category : 'accessing' }
GtLConversationToContinue >> transferredAt [
	^ transferredAt
]

{ #category : 'accessing' }
GtLConversationToContinue >> updatedAt [
	^ updatedAt
]

{ #category : 'printing' }
GtLConversationToContinue >> updatedText [
	^ updatedAt
		ifNil: [ '' ]
		ifNotNil: [ :aTime | aTime asLocal asDate yyyymmdd , ' ' , (aTime asLocal asTime print24 first: 5) ]
]

{ #category : 'converting' }
GtLConversationToContinue >> writeSpecParametersTo: aDictionary [
	conversationId
		ifNotNil: [ aDictionary at: 'conversationId' put: conversationId ].
	title ifNotNil: [ aDictionary at: 'title' put: title ].
	transfer ifNotNil: [ aDictionary at: 'transfer' put: transfer ].
	transferredAt ifNotNil: [ aDictionary at: 'at' put: transferredAt printString ].
	self keepsOriginalTranscript
		ifTrue: [ aDictionary at: 'keepsOriginalTranscript' put: true ]
]

{ #category : 'converting' }
GtLConversationToContinue >> writeTranscriptAndFolderTo: aDictionary [
	transcript ifNotNil: [ aDictionary at: 'transcript' put: transcript ].
	directory ifNotNil: [ aDictionary at: 'directory' put: directory ].
	updatedAt ifNotNil: [ aDictionary at: 'updatedAt' put: updatedAt printString ].
	recordedFolderExists
		ifNotNil: [ aDictionary at: 'recordedFolderDeleted' put: recordedFolderExists not ]
]
