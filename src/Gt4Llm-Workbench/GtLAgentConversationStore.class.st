"
I am the conversations that an agent keeps in its own store, outside any work session.

A new work session of that agent can continue one of them, even when the folder it ran in is gone.

My subclasses each read one kind of store through gt4llm's session reading layer: {{gtClass:GtLClaudeFolderConversations}} reads a Claude folder and {{gtClass:GtLCodexHomeConversations}} a Codex home. The workbench keeps one of me per store, and the agent kind gives it to a request ({{gtMethod:GtLAgentKind>>#continuableConversationsFor:}}). Each conversation is a {{gtClass:GtLConversationToContinue}}.

- I read in the background, through the workbench's scheduler ({{gtMethod:GtLWorkbench>>#inBackground:named:noting:then:}}), and never in the UI process; while a read runs its promise is pending ({{gtMethod:GtLAgentConversationStore>>#isReading}}). Asking for my conversations starts the first read ({{gtMethod:GtLAgentConversationStore>>#conversations}}).
- I read each conversation on its own, so one that cannot be read becomes a read problem and the others are still listed. They are listed latest first, then by id. When a read ends, I announce {{gtClass:GtLContinuableConversationsChanged}}.
- My Conversations view lists them. A row opens the New session form continuing that conversation, or the work session that already has it.
- My Spotter searches them by title, id and recorded folder. It also finds a pasted id that the last read did not list ({{gtMethod:GtLAgentConversationStore>>#gtSearchByPastedIdFor:}}). The New session form opens this Spotter from its Continue a conversation… button.
"
Class {
	#name : 'GtLAgentConversationStore',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'conversations',
		'readIssues',
		'readError',
		'announcer',
		'rereads',
		'readPromise'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLAgentConversationStore >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'accessing' }
GtLAgentConversationStore >> conversationWithId: anId [
	"The conversation of the store with that id, looked up without reading the whole store so it is as fresh as the files; one that the store does not have, for validation to say so."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentConversationStore >> conversationWithPastedId: aString [
	"For a search text that is the id of a conversation of the store: that conversation, looked up as GtLWorkSessionRequest>>#continueConversationWithId: does, so one the last read does not list is found too; nil when no transcript has that id, so that a word no conversation matches offers nothing."

	| aConversation |
	(GtLConversationToContinue isConversationId: aString) ifFalse: [ ^ nil ].
	aConversation := self conversationWithId: aString.
	^ aConversation transcript ifNotNil: [ aConversation ]
]

{ #category : 'accessing' }
GtLAgentConversationStore >> conversations [
	"Every conversation read, the latest first; empty until the first read ended, which asking starts."

	conversations ifNil: [ self readInBackground ].
	^ conversations ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLAgentConversationStore >> conversationsOfDeletedFoldersOnly: aBoolean matching: aString [
	"Every conversation, or with aBoolean only those whose recorded folder is deleted; with aString, those whose title, id or recorded folder has it (GtLConversationToContinue>>#matches:)."

	^ self conversations
		select: [ :each | 
			(aBoolean not or: [ each isRecordedFolderDeleted ])
				and: [ each matches: aString ] ]
]

{ #category : 'searching' }
GtLAgentConversationStore >> conversationsToSearch [
	"What a search of the Spotter lists: the conversations once the read that asking for them starts has ended, so that the first search finds them. The Spotter searches in a background process, which waits for the read through the workbench's poller; in the UI process it does not wait."

	self conversations.
	GtLUiProcess isTheActiveProcess ifTrue: [ ^ self conversations ].
	workbench system poller waitUntil: [ self isReading not ] timeout: 10 seconds.
	^ self conversations
]

{ #category : 'searching' }
GtLAgentConversationStore >> conversationsWithPastedId: aString [
	"The conversation with id aString when the last read does not list it, found by its file name; none otherwise."

	(self conversationsToSearch
		anySatisfy: [ :each | each conversationId = aString ]) ifTrue: [ ^ #() ].
	^ (self conversationWithPastedId: aString)
		ifNil: [ #() ]
		ifNotNil: [ :aConversation | {aConversation} ]
]

{ #category : 'views' }
GtLAgentConversationStore >> gtConversationsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Conversations';
		priority: 1;
		question: 'Which conversations does ' , self sourceText
				, ' keep, the latest first, which have lost their recorded folder, and which work session has each? A click opens the New session form continuing it, or the work session that has it; the Spotter of the toolbar searches them.';
		items: [ self conversations ];
		column: 'Title' text: [ :each | each title ifEmpty: [ each conversationId ] ];
		column: 'Updated'
			text: [ :each | each updatedText ]
			width: 120;
		column: 'Recorded folder'
			text: [ :each | 
				(each directory ifNil: [ '?' ]) asRopedText
					foreground: (each isRecordedFolderDeleted
							ifTrue: [ Color orange darker ]
							ifFalse: [ Color black ]) ];
		column: 'Work session'
			text: [ :each | 
				(each ownerIn: workbench)
					ifNil: [ '' ]
					ifNotNil: [ :aWorkSession | aWorkSession name ] ]
			width: 120;
		column: 'Id'
			text: [ :each | 
				each conversationId asRopedText
					glamorousCodeFont;
					glamorousCodeTinySize ];
		send: [ :each | self objectToOpenFor: each ];
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Read the store again'
			action: [ self refresh ];
		updateWhen: GtLContinuableConversationsChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLAgentConversationStore >> gtReadProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Read problems';
		priority: 20;
		question: 'What could the last read of ' , self sourceText , ' not read, and did it fail?';
		items: [ self readProblems ];
		updateWhen: GtLContinuableConversationsChanged in: [ self announcer ]
]

{ #category : 'searching' }
GtLAgentConversationStore >> gtSearchByFolderFor: aSearch [
	"Also by the state of the folder: 'deleted' finds the conversations whose recorded folder is gone."

	<gtSearch>
	^ aSearch list
		priority: 30;
		title: 'Conversations by recorded folder';
		items: [ self conversationsToSearch ];
		itemName: [ :each | self searchTextOf: each leading: (each directory ifNil: [ '?' ]) ];
		filter: (GtSpotterSubstringFilter new
				itemString: [ :each | (each directory ifNil: [ '' ]) , ' ' , each recordedFolderStateText ]);
		wantsToDisplayOnEmptyQuery: false
]

{ #category : 'searching' }
GtLAgentConversationStore >> gtSearchByIdFor: aSearch [
	<gtSearch>
	^ aSearch list
		priority: 20;
		title: 'Conversations by id';
		items: [ self conversationsToSearch ];
		itemName: [ :each | self searchTextOf: each leading: each conversationId ];
		filter: (GtSpotterSubstringFilter new itemString: [ :each | each conversationId ]);
		wantsToDisplayOnEmptyQuery: false
]

{ #category : 'searching' }
GtLAgentConversationStore >> gtSearchByPastedIdFor: aSearch [
	"A pasted id that no listed conversation has, such as one written since the folder was read, is looked up by its file name."

	<gtSearch>
	^ aSearch explicit
		priority: 5;
		title: 'Conversation with this id';
		search: [ :aContext | self conversationsWithPastedId: aContext searchQuery trimBoth ];
		itemName: [ :each | self searchTextOf: each leading: 'Continue ' , each conversationId ]
]

{ #category : 'searching' }
GtLAgentConversationStore >> gtSearchByTitleFor: aSearch [
	<gtSearch>
	^ aSearch list
		priority: 10;
		title: 'Conversations by title';
		items: [ self conversationsToSearch ];
		itemName: [ :each | self searchTextOf: each leading: (each title ifEmpty: [ each conversationId ]) ];
		filter: (GtSpotterSubstringFilter new itemString: [ :each | each title ]);
		itemsLimit: 20;
		wantsToDisplayOnEmptyQuery: true
]

{ #category : 'searching' }
GtLAgentConversationStore >> gtSearchReadProblemsFor: aSearch [
	"Why a conversation may be missing: what the last read could not read."

	<gtSearch>
	^ aSearch list
		priority: 90;
		title: 'Read problems';
		items: [ self conversationsToSearch.
			self readProblems ];
		itemName: [ :each | each asRopedText foreground: Color red darker ];
		filterBySubstring;
		wantsToDisplayOnEmptyQuery: true
]

{ #category : 'testing' }
GtLAgentConversationStore >> isRead [
	^ conversations notNil
]

{ #category : 'testing' }
GtLAgentConversationStore >> isReading [
	"Whether my read runs: its promise is pending."

	^ readPromise notNil and: [ readPromise isPending ]
]

{ #category : 'printing' }
GtLAgentConversationStore >> label [
	^ 'the conversations of ' , self sourceText
]

{ #category : 'actions' }
GtLAgentConversationStore >> newSessionFrom: aConversation [
	^ workbench newSessionDraft
		continueConversation: aConversation;
		yourself
]

{ #category : 'actions' }
GtLAgentConversationStore >> objectToOpenFor: aConversation [
	"A click on a conversation: the workbench's New session form continuing it, or the work session that has it."

	(aConversation ownerIn: workbench) ifNotNil: [ :aWorkSession | ^ aWorkSession ].
	workbench isReadOnly ifTrue: [ ^ aConversation ].
	^ self newSessionFrom: aConversation
]

{ #category : 'accessing' }
GtLAgentConversationStore >> ownerTextOf: aConversation [
	^ (aConversation ownerIn: workbench)
		ifNil: [ '' ]
		ifNotNil: [ :aWorkSession | 'continue it in ' , aWorkSession name ]
]

{ #category : 'printing' }
GtLAgentConversationStore >> printOn: aStream [
	aStream nextPutAll: 'Conversations of ' , self sourceText.
	conversations
		ifNotNil: [ aStream
				nextPutAll: ': ';
				print: conversations size;
				nextPutAll: ', ';
				print: (conversations count: [ :each | each isRecordedFolderDeleted ]);
				nextPutAll: ' of deleted folders' ]
]

{ #category : 'reading' }
GtLAgentConversationStore >> read [
	"In the caller's process, once over the store; what cannot be read is a read problem and the others are listed. The latest first, as gt4llm's session stores sort their sessions (GtLSessionStore>>#sessions), then by id."

	| theProblems |
	theProblems := OrderedCollection new.
	conversations := (self readConversationsNoting: theProblems) asArray
			sorted: [ :a :b | 
				| aTime bTime |
				aTime := a updatedAt ifNil: [ DateAndTime epoch ].
				bTime := b updatedAt ifNil: [ DateAndTime epoch ].
				aTime = bTime
					ifTrue: [ a conversationId <= b conversationId ]
					ifFalse: [ aTime > bTime ] ].
	readIssues := theProblems asArray.
	readError := nil
]

{ #category : 'reading' }
GtLAgentConversationStore >> readConversationsNoting: theProblems [
	"Every conversation of the store, each read on its own: what cannot be read is added to theProblems as text, and the others are answered, in any order."

	^ self subclassResponsibility
]

{ #category : 'reading' }
GtLAgentConversationStore >> readInBackground [
	"As background work of the workbench (GtLWorkbench>>#inBackground:named:noting:then:): in a process of its own in the workbench image, the caller's in the examples. A Refresh asked during a read reads again after it; a failed read leaves the last list (or none), so showing it starts no read again."

	self isReading ifTrue: [ ^ rereads := true ].
	rereads := false.
	readPromise := workbench
			inBackground: [ [ self read ]
					on: Error
					do: [ :anError | 
						conversations ifNil: [ conversations := #() ].
						readError := 'the read failed: ' , anError description ] ]
			named: 'GtL read of ' , self sourceText
			noting: 'reading ' , self sourceText , ': '
			then: [ :aValue | 
				self announcer announce: GtLContinuableConversationsChanged new.
				rereads ifTrue: [ self readInBackground ] ]
]

{ #category : 'accessing' }
GtLAgentConversationStore >> readProblems [
	^ (readError ifNil: [ #() ] ifNotNil: [ {readError} ]) , readIssues
]

{ #category : 'reading' }
GtLAgentConversationStore >> refresh [
	self readInBackground
]

{ #category : 'printing' }
GtLAgentConversationStore >> searchCaption [
	"What the New session form says about where it searches, under its Continue in a new work session… button; nil: nothing."

	^ nil
]

{ #category : 'searching' }
GtLAgentConversationStore >> searchTextOf: aConversation leading: aString [
	"A row of the Spotter: aString, then in gray the title when aString is not it, the time, the state of the recorded folder and the work session that has it."

	| theDetails anOwnerText aText |
	anOwnerText := self ownerTextOf: aConversation.
	theDetails := {aString = aConversation title
				ifTrue: [ '' ]
				ifFalse: [ aConversation title ].
			aConversation updatedText.
			aConversation recordedFolderStateText} reject: [ :each | each isEmptyOrNil ].
	aText := aString asRopedText.
	aText
		append: (('   ' , (' · ' join: theDetails)) asRopedText
				foreground: GtLTextStyles hintColor).
	anOwnerText
		ifNotEmpty: [ aText append: ((' · ' , anOwnerText) asRopedText foreground: Color red darker) ].
	^ aText
]

{ #category : 'printing' }
GtLAgentConversationStore >> searchTooltip [
	^ 'Search the conversations by title, id or recorded folder, or paste an id'
]

{ #category : 'initialization' }
GtLAgentConversationStore >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	rereads := false.
	readIssues := #()
]

{ #category : 'printing' }
GtLAgentConversationStore >> sourceText [
	"The agent's store, in the words of a sentence: the Claude folder …, the Codex home …"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentConversationStore >> workbench [
	^ workbench
]
